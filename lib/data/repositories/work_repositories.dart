import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/authz.dart';
import '../../core/utils/error_mapper.dart';
import '../database/app_database.dart';
import '../models/models.dart';

class OrderRepository {
  OrderRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;
  final _uuid = const Uuid();

  Future<List<Map<String, Object?>>> listOrders() async {
    final db = await _db.database;
    return db.rawQuery('''
      SELECT o.*, s.name as style_name, s.code as style_code,
        (SELECT COUNT(*) FROM order_assignments oa WHERE oa.order_id = o.id) as assignment_count
      FROM orders o
      JOIN styles s ON s.id = o.style_id
      ORDER BY o.created_at DESC
    ''');
  }

  Future<Order?> getOrder(String id) async {
    final db = await _db.database;
    final rows = await db.query(
      'orders',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Order.fromMap(rows.first);
  }

  Future<Order> saveOrder({
    String? id,
    required String orderNo,
    required String customerName,
    required String styleId,
    required int quantity,
    required String status,
    String? dueDate,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final order = Order(
      id: id ?? _uuid.v4(),
      orderNo: orderNo.trim(),
      customerName: customerName.trim(),
      styleId: styleId,
      quantity: quantity,
      status: status,
      dueDate: (dueDate == null || dueDate.isEmpty) ? null : dueDate,
      createdAt: AppUtils.nowIso(),
    );
    try {
      if (id == null) {
        await db.insert('orders', order.toMap());
      } else {
        final existing = await db.query(
          'orders',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        final createdAt = existing.isNotEmpty
            ? existing.first['created_at'] as String
            : order.createdAt;
        await db.update(
          'orders',
          {...order.toMap(), 'created_at': createdAt},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      return (await getOrder(order.id))!;
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not save order.');
    }
  }

  Future<List<Map<String, Object?>>> listAssignments(String orderId) async {
    final db = await _db.database;
    return db.rawQuery(
      '''
      SELECT oa.*, w.name as worker_name, op.name as operation_name
      FROM order_assignments oa
      JOIN workers w ON w.id = oa.worker_id
      JOIN operations op ON op.id = oa.operation_id
      WHERE oa.order_id = ?
      ORDER BY w.name COLLATE NOCASE, op.name COLLATE NOCASE
    ''',
      [orderId],
    );
  }

  Future<List<Map<String, Object?>>> listAssignmentsForWorker(
    String workerId, {
    AppUser? actor,
  }) async {
    Authz.requireWorkerOwner(actor, workerId);
    final db = await _db.database;
    return db.rawQuery(
      '''
      SELECT oa.*, o.order_no, o.customer_name, s.name as style_name, s.code as style_code, op.name as operation_name
      FROM order_assignments oa
      JOIN orders o ON o.id = oa.order_id
      JOIN styles s ON s.id = o.style_id
      JOIN operations op ON op.id = oa.operation_id
      WHERE oa.worker_id = ? AND oa.status = 'active' AND o.status = 'open'
      ORDER BY o.created_at DESC, op.name COLLATE NOCASE
    ''',
      [workerId],
    );
  }

  Future<void> addAssignment({
    required String orderId,
    required String workerId,
    required String styleOperationId,
    required String operationId,
    required double rateSnapshot,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    try {
      await db.insert('order_assignments', {
        'id': _uuid.v4(),
        'order_id': orderId,
        'worker_id': workerId,
        'style_operation_id': styleOperationId,
        'operation_id': operationId,
        'rate_snapshot': rateSnapshot,
        'assigned_date': AppUtils.dateKey(DateTime.now()),
        'status': 'active',
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not assign worker.');
    }
  }

  Future<void> removeAssignment(String id, {AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM production_submissions WHERE assignment_id = ?',
            [id],
          ),
        ) ??
        0;
    if (count > 0) {
      throw friendlyError(
        Exception(
          'Cannot remove assignment with existing submissions. Deactivate instead.',
        ),
      );
    }
    await db.delete('order_assignments', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setAssignmentStatus(
    String id,
    String status, {
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    await db.update(
      'order_assignments',
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

class SubmissionRepository {
  SubmissionRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;
  final _uuid = const Uuid();

  Future<List<Map<String, Object?>>> listForWorker(
    String workerId, {
    AppUser? actor,
  }) async {
    Authz.requireWorkerOwner(actor, workerId);
    final db = await _db.database;
    return db.rawQuery(
      '''
      SELECT ps.*, o.order_no, s.name as style_name, op.name as operation_name, oa.rate_snapshot
      FROM production_submissions ps
      JOIN orders o ON o.id = ps.order_id
      JOIN styles s ON s.id = o.style_id
      JOIN operations op ON op.id = ps.operation_id
      JOIN order_assignments oa ON oa.id = ps.assignment_id
      WHERE ps.worker_id = ?
      ORDER BY ps.work_date DESC, ps.submitted_at DESC
    ''',
      [workerId],
    );
  }

  Future<List<Map<String, Object?>>> listPending({AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    return db.rawQuery('''
      SELECT ps.*, w.name as worker_name, o.order_no, s.name as style_name, op.name as operation_name, oa.rate_snapshot
      FROM production_submissions ps
      JOIN workers w ON w.id = ps.worker_id
      JOIN orders o ON o.id = ps.order_id
      JOIN styles s ON s.id = o.style_id
      JOIN operations op ON op.id = ps.operation_id
      JOIN order_assignments oa ON oa.id = ps.assignment_id
      WHERE ps.status = 'pending'
      ORDER BY ps.work_date DESC, w.name COLLATE NOCASE
    ''');
  }

  Future<List<Map<String, Object?>>> listForReview({
    String? weekKey,
    String? status,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (weekKey != null && weekKey.isNotEmpty) {
      where.add('ps.week_key = ?');
      args.add(weekKey);
    }
    if (status != null && status.isNotEmpty) {
      where.add('ps.status = ?');
      args.add(status);
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    return db.rawQuery('''
      SELECT ps.*, w.name as worker_name, o.order_no, s.name as style_name, op.name as operation_name, oa.rate_snapshot
      FROM production_submissions ps
      JOIN workers w ON w.id = ps.worker_id
      JOIN orders o ON o.id = ps.order_id
      JOIN styles s ON s.id = o.style_id
      JOIN operations op ON op.id = ps.operation_id
      JOIN order_assignments oa ON oa.id = ps.assignment_id
      $whereSql
      ORDER BY ps.status = 'pending' DESC, ps.work_date DESC, w.name COLLATE NOCASE
    ''', args);
  }

  Future<void> submit({
    required String assignmentId,
    required String workerId,
    required String orderId,
    required String operationId,
    required int quantity,
    required DateTime workDate,
    AppUser? actor,
  }) async {
    Authz.requireWorkerOwner(actor, workerId);
    if (quantity <= 0) {
      throw friendlyError(Exception('Quantity must be greater than zero.'));
    }
    final db = await _db.database;
    final dateKey = AppUtils.dateKey(workDate);
    try {
      // guard: no duplicate pending/approved for same assignment+date (also enforced by index)
      final existing = await db.query(
        'production_submissions',
        where: "assignment_id = ? AND work_date = ? AND status IN ('pending','approved')",
        whereArgs: [assignmentId, dateKey],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw friendlyError(
          Exception(
            'A submission already exists for this assignment on $dateKey.',
          ),
        );
      }
      await db.insert('production_submissions', {
        'id': _uuid.v4(),
        'assignment_id': assignmentId,
        'worker_id': workerId,
        'order_id': orderId,
        'operation_id': operationId,
        'quantity': quantity,
        'work_date': dateKey,
        'week_key': AppUtils.weekKey(workDate),
        'status': AppConstants.statusPending,
        'submitted_at': AppUtils.nowIso(),
        'reviewed_at': null,
        'reviewer_note': null,
        'approved_quantity': null,
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not submit production.');
    }
  }

  Future<void> review({
    required String submissionId,
    required bool approve,
    int? approvedQuantity,
    String? note,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    try {
      final rows = await db.query(
        'production_submissions',
        where: 'id = ?',
        whereArgs: [submissionId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw friendlyError(Exception('Submission not found.'));
      }
      final sub = ProductionSubmission.fromMap(rows.first);
      if (sub.status != AppConstants.statusPending) {
        throw friendlyError(
          Exception('Only pending submissions can be reviewed.'),
        );
      }
      final qty = approve ? (approvedQuantity ?? sub.quantity) : null;
      if (approve && (qty == null || qty <= 0 || qty > sub.quantity)) {
        throw friendlyError(
          Exception(
            'Approved quantity must be greater than 0 and not more than submitted quantity.',
          ),
        );
      }
      if (approve) {
        final paid = await db.query(
          'payment_records',
          where: 'worker_id = ? AND week_key = ? AND status = ?',
          whereArgs: [sub.workerId, sub.weekKey, AppConstants.statusPaid],
          limit: 1,
        );
        if (paid.isNotEmpty) {
          throw friendlyError(
            Exception(
              'This week has already been paid for this worker. Approving more submissions for a paid week is not allowed. Record the extra work in a later unpaid week/adjustment.',
            ),
          );
        }
      }
      await db.update(
        'production_submissions',
        {
          'status': approve
              ? AppConstants.statusApproved
              : AppConstants.statusRejected,
          'approved_quantity': qty,
          'reviewer_note': (note == null || note.trim().isEmpty)
              ? null
              : note.trim(),
          'reviewed_at': AppUtils.nowIso(),
        },
        where: 'id = ? AND status = ?',
        whereArgs: [submissionId, AppConstants.statusPending],
      );
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not review submission.');
    }
  }
}

class PaymentRepository {
  PaymentRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;
  final _uuid = const Uuid();

  /// Returns weekly earning summaries per worker (approved submissions).
  Future<List<Map<String, Object?>>> weeklySummaries({
    String? weekKey,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final where = weekKey != null && weekKey.isNotEmpty
        ? 'AND ps.week_key = ?'
        : '';
    final args = <Object?>[];
    if (weekKey != null && weekKey.isNotEmpty) args.add(weekKey);
    return db.rawQuery('''
      SELECT ps.worker_id, w.name as worker_name, ps.week_key,
        SUM(ps.approved_quantity) as approved_pieces,
        SUM(ps.approved_quantity * oa.rate_snapshot) as gross_amount,
        COUNT(ps.id) as submission_count
      FROM production_submissions ps
      JOIN workers w ON w.id = ps.worker_id
      JOIN order_assignments oa ON oa.id = ps.assignment_id
      WHERE ps.status = 'approved' $where
      GROUP BY ps.worker_id, w.name, ps.week_key
      ORDER BY ps.week_key DESC, w.name COLLATE NOCASE
    ''', args);
  }

  Future<List<Map<String, Object?>>> listPaymentRecords({
    String? weekKey,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final where = weekKey != null && weekKey.isNotEmpty
        ? 'WHERE pr.week_key = ?'
        : '';
    final args = <Object?>[if (weekKey != null && weekKey.isNotEmpty) weekKey];
    return db.rawQuery('''
      SELECT pr.*, w.name as worker_name
      FROM payment_records pr
      JOIN workers w ON w.id = pr.worker_id
      $where
      ORDER BY pr.week_key DESC, w.name COLLATE NOCASE
    ''', args);
  }

  Future<Map<String, Object?>?> getPaymentRecord(
    String workerId,
    String weekKey, {
    AppUser? actor,
  }) async {
    Authz.requireWorkerOwner(actor, workerId);
    final db = await _db.database;
    final rows = await db.query(
      'payment_records',
      where: 'worker_id = ? AND week_key = ?',
      whereArgs: [workerId, weekKey],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Creates/updates a weekly payment record from approved submissions not yet paid.
  /// Returns the record map.
  ///
  /// Post-paid-week policy (safe): if a week record is already PAID, it is immutable.
  /// Newly approved submissions for that same week are NOT attached to the paid record
  /// and must be handled via a separate future adjustment flow (not in Phase 1).
  Future<Map<String, Object?>> generateOrRefreshRecord({
    required String workerId,
    required String weekKey,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    try {
      return await db.transaction((txn) async {
        // compute approved amount for submissions not already linked to a payment item
        final totals = await txn.rawQuery(
          '''
          SELECT COALESCE(SUM(ps.approved_quantity * oa.rate_snapshot), 0) as amount,
                 COUNT(ps.id) as cnt
          FROM production_submissions ps
          JOIN order_assignments oa ON oa.id = ps.assignment_id
          LEFT JOIN payment_items pi ON pi.submission_id = ps.id
          WHERE ps.worker_id = ? AND ps.week_key = ? AND ps.status = 'approved' AND pi.id IS NULL
        ''',
          [workerId, weekKey],
        );
        final cnt = (totals.first['cnt'] as num).toInt();

        final existing = await txn.query(
          'payment_records',
          where: 'worker_id = ? AND week_key = ?',
          whereArgs: [workerId, weekKey],
          limit: 1,
        );
        String recordId;
        if (existing.isEmpty) {
          recordId = _uuid.v4();
          await txn.insert('payment_records', {
            'id': recordId,
            'worker_id': workerId,
            'week_key': weekKey,
            'gross_amount': 0,
            'status': AppConstants.statusUnpaid,
            'paid_at': null,
            'note': null,
            'created_at': AppUtils.nowIso(),
          });
        } else {
          recordId = existing.first['id'] as String;
          final status = existing.first['status'] as String;
          if (status == AppConstants.statusPaid) {
            // do not mutate a paid record (post-paid-week safe policy)
            return existing.first;
          }
        }

        // link approved submissions not yet linked
        if (cnt > 0) {
          final rows = await txn.rawQuery(
            '''
            SELECT ps.id as submission_id, (ps.approved_quantity * oa.rate_snapshot) as amount
            FROM production_submissions ps
            JOIN order_assignments oa ON oa.id = ps.assignment_id
            LEFT JOIN payment_items pi ON pi.submission_id = ps.id
            WHERE ps.worker_id = ? AND ps.week_key = ? AND ps.status = 'approved' AND pi.id IS NULL
          ''',
            [workerId, weekKey],
          );
          for (final r in rows) {
            await txn.insert('payment_items', {
              'id': _uuid.v4(),
              'payment_record_id': recordId,
              'submission_id': r['submission_id'],
              'amount': (r['amount'] as num).toDouble(),
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }

        // Recompute total from linked items (source of truth for this record).
        final sum = await txn.rawQuery(
          'SELECT COALESCE(SUM(amount),0) as total FROM payment_items WHERE payment_record_id = ?',
          [recordId],
        );
        await txn.update(
          'payment_records',
          {'gross_amount': (sum.first['total'] as num).toDouble()},
          where: 'id = ?',
          whereArgs: [recordId],
        );

        final rec = await txn.query(
          'payment_records',
          where: 'id = ?',
          whereArgs: [recordId],
          limit: 1,
        );
        return rec.first;
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not generate payment record.');
    }
  }

  Future<void> markPaid(String recordId, {String? note, AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    try {
      await db.transaction((txn) async {
        final rows = await txn.query(
          'payment_records',
          where: 'id = ?',
          whereArgs: [recordId],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw friendlyError(Exception('Payment record not found.'));
        }
        if (rows.first['status'] == AppConstants.statusPaid) {
          return; // idempotent
        }
        final amount = (rows.first['gross_amount'] as num).toDouble();
        if (amount <= 0) {
          throw friendlyError(
            Exception('Cannot mark as paid: amount is zero.'),
          );
        }
        await txn.update(
          'payment_records',
          {
            'status': AppConstants.statusPaid,
            'paid_at': AppUtils.nowIso(),
            'note': (note == null || note.trim().isEmpty)
                ? rows.first['note']
                : note.trim(),
          },
          where: 'id = ?',
          whereArgs: [recordId],
        );
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not mark payment as paid.');
    }
  }

  Future<List<Map<String, Object?>>> workerPaymentHistory(
    String workerId, {
    AppUser? actor,
  }) async {
    Authz.requireWorkerOwner(actor, workerId);
    final db = await _db.database;
    return db.rawQuery(
      '''
      SELECT pr.* FROM payment_records pr
      WHERE pr.worker_id = ?
      ORDER BY pr.week_key DESC
    ''',
      [workerId],
    );
  }

  Future<Map<String, Object?>> workerEarningsSummary(
    String workerId, {
    AppUser? actor,
  }) async {
    Authz.requireWorkerOwner(actor, workerId);
    final db = await _db.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN ps.status='approved' THEN ps.approved_quantity * oa.rate_snapshot ELSE 0 END),0) as approved_amount,
        COALESCE(SUM(CASE WHEN ps.status='approved' THEN ps.approved_quantity ELSE 0 END),0) as approved_pieces,
        COALESCE(SUM(CASE WHEN ps.status='pending' THEN ps.quantity ELSE 0 END),0) as pending_pieces
      FROM production_submissions ps
      JOIN order_assignments oa ON oa.id = ps.assignment_id
      WHERE ps.worker_id = ?
    ''',
      [workerId],
    );
    final paid = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(gross_amount),0) as paid_amount FROM payment_records WHERE worker_id = ? AND status = 'paid'
    ''',
      [workerId],
    );
    return {
      ...rows.first,
      'paid_amount': (paid.first['paid_amount'] as num).toDouble(),
    };
  }
}

class DashboardRepository {
  DashboardRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;

  Future<Map<String, Object?>> managerStats({AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final workers =
        Sqflite.firstIntValue(
          await db.rawQuery("SELECT COUNT(*) FROM workers WHERE is_active = 1"),
        ) ??
        0;
    final styles =
        Sqflite.firstIntValue(
          await db.rawQuery("SELECT COUNT(*) FROM styles WHERE is_active = 1"),
        ) ??
        0;
    final orders =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM orders WHERE status = 'open'",
          ),
        ) ??
        0;
    final pending =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM production_submissions WHERE status = 'pending'",
          ),
        ) ??
        0;
    final week = AppUtils.weekKey(DateTime.now());
    final weekRow = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(ps.approved_quantity),0) as pieces,
             COALESCE(SUM(ps.approved_quantity * oa.rate_snapshot),0) as amount
      FROM production_submissions ps
      JOIN order_assignments oa ON oa.id = ps.assignment_id
      WHERE ps.status = 'approved' AND ps.week_key = ?
    ''',
      [week],
    );
    return {
      'workers': workers,
      'styles': styles,
      'open_orders': orders,
      'pending_approvals': pending,
      'week_key': week,
      'week_pieces': (weekRow.first['pieces'] as num).toInt(),
      'week_amount': (weekRow.first['amount'] as num).toDouble(),
    };
  }
}
