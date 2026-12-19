import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/app_exception.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/authz.dart';
import '../../core/utils/error_mapper.dart';
import '../database/app_database.dart';
import '../models/models.dart';

bool _isDateKey(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
  try {
    DateTime.parse(value);
    return true;
  } on FormatException {
    return false;
  }
}

class OrderRepository {
  OrderRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;
  final _uuid = const Uuid();

  /// Lists orders with optional search/filters without changing stored data.
  /// Progress columns are read-only aggregates; rejected submissions are not
  /// counted as approved production.
  Future<List<Map<String, Object?>>> listOrders({
    String? search,
    String? status,
    String? styleId,
    String? dueFrom,
    String? dueTo,
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    final query = search?.trim().toLowerCase() ?? '';
    if (query.isNotEmpty) {
      where.add('''(o.order_no LIKE ? OR o.customer_name LIKE ?
        OR s.name LIKE ? OR s.code LIKE ?)''');
      args.addAll(List.filled(4, '%$query%'));
    }
    if (status != null && status.isNotEmpty) {
      where.add('o.status = ?');
      args.add(status);
    }
    if (styleId != null && styleId.isNotEmpty) {
      where.add('o.style_id = ?');
      args.add(styleId);
    }
    if (dueFrom != null && dueFrom.isNotEmpty) {
      where.add('o.due_date IS NOT NULL AND o.due_date >= ?');
      args.add(dueFrom);
    }
    if (dueTo != null && dueTo.isNotEmpty) {
      where.add('o.due_date IS NOT NULL AND o.due_date <= ?');
      args.add(dueTo);
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    return db.rawQuery('''
      SELECT o.*, s.name as style_name, s.code as style_code,
        (SELECT COUNT(*) FROM order_assignments oa WHERE oa.order_id = o.id) as assignment_count,
        (SELECT COALESCE(SUM(ps.quantity), 0) FROM production_submissions ps
          WHERE ps.order_id = o.id AND ps.status IN ('pending','approved')) as submitted_pieces,
        (SELECT COALESCE(SUM(ps.quantity), 0) FROM production_submissions ps
          WHERE ps.order_id = o.id AND ps.status = 'pending') as pending_pieces,
        (SELECT COALESCE(SUM(COALESCE(ps.approved_quantity, 0)), 0) FROM production_submissions ps
          WHERE ps.order_id = o.id AND ps.status = 'approved') as approved_pieces
      FROM orders o
      JOIN styles s ON s.id = o.style_id
      $whereSql
      ORDER BY o.created_at DESC
    ''', args);
  }

  /// True when any submission exists. Orders with history must not change
  /// identity/style/quantity because historical records reference them.
  Future<bool> orderHasHistory(String orderId) async {
    final db = await _db.database;
    final rows = await db.query(
      'production_submissions',
      columns: ['id'],
      where: 'order_id = ?',
      whereArgs: [orderId],
      limit: 1,
    );
    return rows.isNotEmpty;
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

  /// Creates or updates an order. Validation and the duplicate check run in a
  /// transaction so history cannot be split across an inconsistent write.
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
    final cleanNo = orderNo.trim();
    final cleanCustomer = customerName.trim();
    final cleanDue = (dueDate == null || dueDate.trim().isEmpty)
        ? null
        : dueDate.trim();
    if (cleanNo.isEmpty || cleanNo.length > 40) {
      throw const AppException(
        'Enter an order number (maximum 40 characters).',
        code: 'invalid_order_no',
      );
    }
    if (cleanCustomer.isEmpty || cleanCustomer.length > 120) {
      throw const AppException(
        'Enter a customer name (maximum 120 characters).',
        code: 'invalid_customer',
      );
    }
    if (quantity <= 0) {
      throw const AppException(
        'Order quantity must be greater than zero.',
        code: 'invalid_quantity',
      );
    }
    if (status != AppConstants.statusOpen &&
        status != AppConstants.statusClosed) {
      throw const AppException('Invalid order status.', code: 'invalid_status');
    }
    if (cleanDue != null && !_isDateKey(cleanDue)) {
      throw const AppException(
        'Enter a valid due date.',
        code: 'invalid_due_date',
      );
    }

    final db = await _db.database;
    final orderId = id ?? _uuid.v4();
    try {
      await db.transaction((txn) async {
        final style = await txn.query(
          'styles',
          columns: ['id', 'is_active'],
          where: 'id = ?',
          whereArgs: [styleId],
          limit: 1,
        );
        if (style.isEmpty) {
          throw const AppException('Style not found.', code: 'not_found');
        }
        if ((style.first['is_active'] as int) != 1 && id == null) {
          throw const AppException(
            'Select an active style.',
            code: 'invalid_style',
          );
        }

        final duplicate = await txn.query(
          'orders',
          columns: ['id'],
          where: 'LOWER(order_no) = ? AND id <> ?',
          whereArgs: [cleanNo.toLowerCase(), orderId],
          limit: 1,
        );
        if (duplicate.isNotEmpty) {
          throw const AppException(
            'Order number already exists. Please use a different order number.',
            code: 'duplicate_order',
          );
        }

        final existing = await txn.query(
          'orders',
          where: 'id = ?',
          whereArgs: [orderId],
          limit: 1,
        );
        var createdAt = AppUtils.nowIso();
        if (id != null) {
          if (existing.isEmpty) {
            throw const AppException('Order not found.', code: 'not_found');
          }
          createdAt = existing.first['created_at'] as String;
          final historyCount =
              Sqflite.firstIntValue(
                await txn.rawQuery(
                  'SELECT COUNT(*) FROM production_submissions WHERE order_id = ?',
                  [orderId],
                ),
              ) ??
              0;
          final hasHistory = historyCount > 0;
          if (hasHistory &&
              (existing.first['order_no'] != cleanNo ||
                  existing.first['style_id'] != styleId ||
                  (existing.first['quantity'] as num).toInt() != quantity)) {
            throw const AppException(
              'Orders with production history cannot change order number, style or quantity.',
              code: 'order_history_locked',
            );
          }
        }

        final order = Order(
          id: orderId,
          orderNo: cleanNo,
          customerName: cleanCustomer,
          styleId: styleId,
          quantity: quantity,
          status: status,
          dueDate: cleanDue,
          createdAt: createdAt,
        );
        if (id == null) {
          await txn.insert('orders', order.toMap());
        } else {
          await txn.update(
            'orders',
            order.toMap(),
            where: 'id = ?',
            whereArgs: [orderId],
          );
        }
      });
      return (await getOrder(orderId))!;
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not save order.');
    }
  }

  /// Only open/closed transitions are supported; closing is reversible and
  /// never deletes assignments or submissions.
  Future<void> setOrderStatus(
    String orderId,
    String status, {
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    if (status != AppConstants.statusOpen &&
        status != AppConstants.statusClosed) {
      throw const AppException('Invalid order status.', code: 'invalid_status');
    }
    final db = await _db.database;
    try {
      await db.transaction((txn) async {
        final rows = await txn.query(
          'orders',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [orderId],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw const AppException('Order not found.', code: 'not_found');
        }
        await txn.update(
          'orders',
          {'status': status},
          where: 'id = ?',
          whereArgs: [orderId],
        );
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not change order status.');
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

  /// New assignments always snapshot the latest style-operation rate.
  /// Callers cannot supply a stale rate: it is resolved from `style_operations`
  /// at save time, so rate updates never rewrite old rows.
  Future<void> addAssignment({
    required String orderId,
    required String workerId,
    required String styleOperationId,
    required String operationId,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    try {
      await db.transaction((txn) async {
        final order = await txn.query(
          'orders',
          columns: ['id', 'style_id', 'status'],
          where: 'id = ?',
          whereArgs: [orderId],
          limit: 1,
        );
        if (order.isEmpty) {
          throw const AppException('Order not found.', code: 'not_found');
        }
        if (order.first['status'] == AppConstants.statusClosed) {
          throw const AppException(
            'This order is closed. Reopen it before assigning work.',
            code: 'order_closed',
          );
        }
        final style = await txn.query(
          'styles',
          columns: ['id', 'is_active'],
          where: 'id = ?',
          whereArgs: [order.first['style_id']],
          limit: 1,
        );
        if (style.isEmpty || (style.first['is_active'] as int) != 1) {
          throw const AppException(
            'This order has an inactive style.',
            code: 'invalid_assignment',
          );
        }

        final styleOp = await txn.query(
          'style_operations',
          columns: ['style_id', 'operation_id', 'rate'],
          where: 'id = ?',
          whereArgs: [styleOperationId],
          limit: 1,
        );
        if (styleOp.isEmpty) {
          throw const AppException(
            'Style operation rate not found.',
            code: 'not_found',
          );
        }
        if (styleOp.first['style_id'] != order.first['style_id'] ||
            styleOp.first['operation_id'] != operationId) {
          throw const AppException(
            'This operation does not belong to the selected style.',
            code: 'invalid_assignment',
          );
        }
        final worker = await txn.query(
          'workers',
          columns: ['id'],
          where: 'id = ? AND is_active = 1',
          whereArgs: [workerId],
          limit: 1,
        );
        if (worker.isEmpty) {
          throw const AppException(
            'Select an active worker.',
            code: 'invalid_assignment',
          );
        }
        final operation = await txn.query(
          'operations',
          columns: ['id'],
          where: 'id = ? AND is_active = 1',
          whereArgs: [operationId],
          limit: 1,
        );
        if (operation.isEmpty) {
          throw const AppException(
            'Select an active operation.',
            code: 'invalid_assignment',
          );
        }
        final duplicate = await txn.query(
          'order_assignments',
          columns: ['id'],
          where: 'order_id = ? AND worker_id = ? AND style_operation_id = ?',
          whereArgs: [orderId, workerId, styleOperationId],
          limit: 1,
        );
        if (duplicate.isNotEmpty) {
          throw const AppException(
            'This worker is already assigned to this operation in this order.',
            code: 'duplicate_assignment',
          );
        }

        final rate = (styleOp.first['rate'] as num).toDouble();
        if (!rate.isFinite || rate < 0) {
          throw const AppException(
            'This style-operation rate is invalid.',
            code: 'invalid_rate',
          );
        }
        await txn.insert('order_assignments', {
          'id': _uuid.v4(),
          'order_id': orderId,
          'worker_id': workerId,
          'style_operation_id': styleOperationId,
          'operation_id': operationId,
          'rate_snapshot': rate,
          'assigned_date': AppUtils.dateKey(DateTime.now()),
          'status': AppConstants.statusActive,
        });
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not assign worker.');
    }
  }

  /// Removal is only allowed when no production was ever recorded. Historical
  /// assignments with submissions must be deactivated instead.
  Future<void> removeAssignment(String id, {AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    try {
      await db.transaction((txn) async {
        final rows = await txn.query(
          'order_assignments',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw const AppException('Assignment not found.', code: 'not_found');
        }
        final count =
            Sqflite.firstIntValue(
              await txn.rawQuery(
                'SELECT COUNT(*) FROM production_submissions WHERE assignment_id = ?',
                [id],
              ),
            ) ??
            0;
        if (count > 0) {
          throw const AppException(
            'Cannot remove an assignment with existing submissions. Deactivate it instead.',
            code: 'assignment_in_use',
          );
        }
        await txn.delete('order_assignments', where: 'id = ?', whereArgs: [id]);
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not remove assignment.');
    }
  }

  /// Deactivation/reactivation changes only the status flag; worker, operation
  /// and rate snapshot stay untouched. Submissions are never rewritten.
  Future<void> setAssignmentStatus(
    String id,
    String status, {
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    if (status != AppConstants.statusActive &&
        status != AppConstants.statusInactive) {
      throw const AppException(
        'Invalid assignment status.',
        code: 'invalid_status',
      );
    }
    final db = await _db.database;
    try {
      await db.transaction((txn) async {
        final rows = await txn.rawQuery(
          '''
          SELECT oa.id, o.status as order_status
          FROM order_assignments oa
          JOIN orders o ON o.id = oa.order_id
          WHERE oa.id = ?
          ''',
          [id],
        );
        if (rows.isEmpty) {
          throw const AppException('Assignment not found.', code: 'not_found');
        }
        if (status == AppConstants.statusActive &&
            rows.first['order_status'] == AppConstants.statusClosed) {
          throw const AppException(
            'Reopen the order before activating this assignment.',
            code: 'order_closed',
          );
        }
        await txn.update(
          'order_assignments',
          {'status': status},
          where: 'id = ?',
          whereArgs: [id],
        );
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not change assignment status.');
    }
  }

  /// Order-level progress with operation-wise and worker-wise breakdowns.
  /// Assigned pieces are derived from the order quantity and active assignments
  /// only where uniquely known; shared worker assignments are reported
  /// separately instead of being double counted.
  Future<Map<String, Object?>> orderProgress(String orderId) async {
    final db = await _db.database;
    final order = await getOrder(orderId);
    if (order == null) {
      throw const AppException('Order not found.', code: 'not_found');
    }
    final quantity = order.quantity;

    final allAssignmentCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM order_assignments WHERE order_id = ?',
            [orderId],
          ),
        ) ??
        0;
    final assignmentRows = await db.rawQuery(
      '''
      SELECT worker_id, operation_id FROM order_assignments
      WHERE order_id = ? AND status = ?
    ''',
      [orderId, AppConstants.statusActive],
    );

    final opWorkerCounts = <String, int>{};
    final workerOps = <String, Set<String>>{};
    for (final row in assignmentRows) {
      final workerId = row['worker_id'] as String;
      final opId = row['operation_id'] as String;
      opWorkerCounts[opId] = (opWorkerCounts[opId] ?? 0) + 1;
      workerOps.putIfAbsent(workerId, () => <String>{}).add(opId);
    }

    final opRows = await db.rawQuery(
      '''
      SELECT op.id as operation_id, op.name as operation_name,
        COUNT(DISTINCT oa.id) as assignment_count,
        SUM(CASE WHEN oa.status = ? THEN 1 ELSE 0 END) as active_assignments,
        COALESCE((SELECT SUM(ps.quantity) FROM production_submissions ps
          WHERE ps.order_id = oa.order_id AND ps.operation_id = op.id), 0) as submitted_pieces,
        COALESCE((SELECT SUM(COALESCE(ps.approved_quantity, 0)) FROM production_submissions ps
          WHERE ps.order_id = oa.order_id AND ps.operation_id = op.id
            AND ps.status = ?), 0) as approved_pieces,
        COALESCE((SELECT SUM(ps.quantity) FROM production_submissions ps
          WHERE ps.order_id = oa.order_id AND ps.operation_id = op.id
            AND ps.status = ?), 0) as pending_pieces
      FROM order_assignments oa
      JOIN operations op ON op.id = oa.operation_id
      WHERE oa.order_id = ?
      GROUP BY op.id, op.name
      ORDER BY op.name COLLATE NOCASE
    ''',
      [
        AppConstants.statusActive,
        AppConstants.statusApproved,
        AppConstants.statusPending,
        orderId,
      ],
    );

    final operations = opRows.map((row) {
      final opId = row['operation_id'] as String;
      final active = (row['active_assignments'] as num).toInt();
      return <String, Object?>{
        'operation_id': opId,
        'operation_name': row['operation_name'] as String,
        'assignment_count': (row['assignment_count'] as num).toInt(),
        'active_assignments': active,
        'assigned_pieces': active > 0 ? quantity : 0,
        'submitted_pieces': (row['submitted_pieces'] as num).toInt(),
        'approved_pieces': (row['approved_pieces'] as num).toInt(),
        'pending_pieces': (row['pending_pieces'] as num).toInt(),
      };
    }).toList();

    final workerRows = await db.rawQuery(
      '''
      SELECT w.id as worker_id, w.name as worker_name,
        COUNT(DISTINCT oa.id) as assignment_count,
        COUNT(DISTINCT CASE WHEN oa.status = ? THEN oa.id END) as active_assignments,
        COALESCE(SUM(ps.quantity), 0) as submitted_pieces,
        COALESCE(SUM(CASE WHEN ps.status = ? THEN COALESCE(ps.approved_quantity, 0) ELSE 0 END), 0) as approved_pieces,
        COALESCE(SUM(CASE WHEN ps.status = ? THEN ps.quantity ELSE 0 END), 0) as pending_pieces
      FROM order_assignments oa
      JOIN workers w ON w.id = oa.worker_id
      LEFT JOIN production_submissions ps ON ps.assignment_id = oa.id
      WHERE oa.order_id = ?
      GROUP BY w.id, w.name
      ORDER BY w.name COLLATE NOCASE
    ''',
      [
        AppConstants.statusActive,
        AppConstants.statusApproved,
        AppConstants.statusPending,
        orderId,
      ],
    );

    final workers = workerRows.map((row) {
      final workerId = row['worker_id'] as String;
      final ops = workerOps[workerId] ?? <String>{};
      var exactOps = 0;
      for (final opId in ops) {
        if ((opWorkerCounts[opId] ?? 0) == 1) exactOps++;
      }
      return <String, Object?>{
        'worker_id': workerId,
        'worker_name': row['worker_name'] as String,
        'assignment_count': (row['assignment_count'] as num).toInt(),
        'active_assignments': (row['active_assignments'] as num).toInt(),
        'assigned_operations': ops.length,
        'exact_assigned_pieces': exactOps * quantity,
        'shared_operation_count': ops.length - exactOps,
        'submitted_pieces': (row['submitted_pieces'] as num).toInt(),
        'approved_pieces': (row['approved_pieces'] as num).toInt(),
        'pending_pieces': (row['pending_pieces'] as num).toInt(),
      };
    }).toList();

    int sumColumn(List<Map<String, Object?>> rows, String key) =>
        rows.fold<int>(0, (sum, r) => sum + (r[key] as num).toInt());

    return {
      'order_quantity': quantity,
      'status': order.status,
      'assignment_count': allAssignmentCount,
      'active_assignment_count': assignmentRows.length,
      'operation_count': opWorkerCounts.length,
      'assigned_pieces': opWorkerCounts.isEmpty ? 0 : quantity,
      'submitted_pieces': sumColumn(workers, 'submitted_pieces'),
      'approved_pieces': sumColumn(workers, 'approved_pieces'),
      'pending_pieces': sumColumn(workers, 'pending_pieces'),
      'operations': operations,
      'workers': workers,
    };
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
    String? workerId,
    String? orderId,
    String? styleId,
    String? operationId,
    String? date,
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
    if (workerId != null && workerId.isNotEmpty) {
      where.add('ps.worker_id = ?');
      args.add(workerId);
    }
    if (orderId != null && orderId.isNotEmpty) {
      where.add('ps.order_id = ?');
      args.add(orderId);
    }
    if (styleId != null && styleId.isNotEmpty) {
      where.add('o.style_id = ?');
      args.add(styleId);
    }
    if (operationId != null && operationId.isNotEmpty) {
      where.add('ps.operation_id = ?');
      args.add(operationId);
    }
    if (date != null && date.isNotEmpty) {
      where.add('ps.work_date = ?');
      args.add(date);
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    return db.rawQuery('''
      SELECT ps.*, w.name as worker_name, u.name as reviewer_name,
             o.order_no, s.name as style_name, op.name as operation_name, oa.rate_snapshot
      FROM production_submissions ps
      JOIN workers w ON w.id = ps.worker_id
      JOIN orders o ON o.id = ps.order_id
      JOIN styles s ON s.id = o.style_id
      JOIN operations op ON op.id = ps.operation_id
      JOIN order_assignments oa ON oa.id = ps.assignment_id
      LEFT JOIN users u ON u.id = ps.reviewed_by
      $whereSql
      ORDER BY ps.status = 'pending' DESC, ps.work_date DESC, w.name COLLATE NOCASE
    ''', args);
  }

  Future<List<Map<String, Object?>>> listReviewHistory(
    String submissionId, {
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    return db.query(
      'submission_reviews',
      where: 'submission_id = ?',
      whereArgs: [submissionId],
      orderBy: 'created_at DESC',
    );
  }

  /// Records production for an active assignment. Validation, duplicate check
  /// and the per-operation order limit run inside one transaction so multiple
  /// workers sharing an operation cannot push totals past the order quantity.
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
      throw const AppException(
        'Quantity must be greater than zero.',
        code: 'invalid_quantity',
      );
    }
    final db = await _db.database;
    final dateKey = AppUtils.dateKey(workDate);
    try {
      await db.transaction((txn) async {
        final rows = await txn.rawQuery(
          '''
          SELECT oa.worker_id, oa.order_id, oa.operation_id, oa.status as assignment_status,
            o.status as order_status, o.quantity as order_quantity
          FROM order_assignments oa
          JOIN orders o ON o.id = oa.order_id
          WHERE oa.id = ?
          ''',
          [assignmentId],
        );
        if (rows.isEmpty) {
          throw const AppException('Assignment not found.', code: 'not_found');
        }
        final row = rows.first;
        if (row['worker_id'] != workerId ||
            row['order_id'] != orderId ||
            row['operation_id'] != operationId) {
          throw const AppException(
            'This assignment does not match the selected worker, order and operation.',
            code: 'invalid_assignment',
          );
        }
        if (row['assignment_status'] != AppConstants.statusActive) {
          throw const AppException(
            'This assignment is inactive. Ask the manager to reactivate it.',
            code: 'assignment_inactive',
          );
        }
        if (row['order_status'] == AppConstants.statusClosed) {
          throw const AppException(
            'This order is closed.',
            code: 'order_closed',
          );
        }

        final existing = await txn.query(
          'production_submissions',
          columns: ['id'],
          where: "assignment_id = ? AND work_date = ? AND status IN ('pending','approved')",
          whereArgs: [assignmentId, dateKey],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          throw AppException(
            'A submission already exists for this assignment on $dateKey.',
            code: 'duplicate_submission',
          );
        }

        final used = await txn.rawQuery(
          '''
          SELECT COALESCE(SUM(quantity), 0) as used
          FROM production_submissions
          WHERE order_id = ? AND operation_id = ? AND status IN ('pending','approved')
          ''',
          [orderId, operationId],
        );
        final orderQuantity = (row['order_quantity'] as num).toInt();
        final usedQty = (used.first['used'] as num).toInt();
        if (usedQty + quantity > orderQuantity) {
          throw AppException(
            'Submitted quantity cannot exceed the order quantity of $orderQuantity for this operation.',
            code: 'quantity_exceeded',
          );
        }

        await txn.insert('production_submissions', {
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
    final trimmedNote = note?.trim();
    if (!approve && (trimmedNote == null || trimmedNote.isEmpty)) {
      throw const AppException(
        'Rejection reason is required.',
        code: 'validation',
      );
    }
    try {
      await db.transaction((txn) async {
        final rows = await txn.query(
          'production_submissions',
          where: 'id = ?',
          whereArgs: [submissionId],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw const AppException('Submission not found.', code: 'not_found');
        }
        final sub = ProductionSubmission.fromMap(rows.first);
        if (sub.status != AppConstants.statusPending) {
          throw const AppException(
            'Only pending submissions can be reviewed.',
            code: 'duplicate_action',
          );
        }
        final qty = approve ? (approvedQuantity ?? sub.quantity) : null;
        if (approve && (qty == null || qty <= 0 || qty > sub.quantity)) {
          throw const AppException(
            'Approved quantity must be greater than 0 and not more than submitted quantity.',
            code: 'invalid_quantity',
          );
        }
        final paid = await txn.query(
          'payment_records',
          where: 'worker_id = ? AND week_key = ? AND status = ?',
          whereArgs: [sub.workerId, sub.weekKey, AppConstants.statusPaid],
          limit: 1,
        );
        if (paid.isNotEmpty) {
          throw const AppException(
            'This week has already been paid for this worker. Paid-week records cannot be changed.',
            code: 'paid_week_locked',
          );
        }
        final now = AppUtils.nowIso();
        final newStatus = approve
            ? AppConstants.statusApproved
            : AppConstants.statusRejected;
        final updated = await txn.update(
          'production_submissions',
          {
            'status': newStatus,
            'approved_quantity': qty,
            'reviewer_note': (trimmedNote == null || trimmedNote.isEmpty)
                ? null
                : trimmedNote,
            'reviewed_at': now,
            'reviewed_by': actor!.id,
          },
          where: 'id = ? AND status = ?',
          whereArgs: [submissionId, AppConstants.statusPending],
        );
        if (updated != 1) {
          throw const AppException(
            'Only pending submissions can be reviewed.',
            code: 'duplicate_action',
          );
        }
        await txn.insert('submission_reviews', {
          'id': _uuid.v4(),
          'submission_id': submissionId,
          'action': approve ? 'approve' : 'reject',
          'previous_status': sub.status,
          'new_status': newStatus,
          'submitted_quantity': sub.quantity,
          'approved_quantity': qty,
          'reviewer_id': actor.id,
          'reviewer_name': actor.name,
          'note': (trimmedNote == null || trimmedNote.isEmpty)
              ? null
              : trimmedNote,
          'created_at': now,
        });
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not review submission.');
    }
  }

  /// Safe correction workflow: reopens a reviewed submission for re-review.
  /// Does not overwrite history; records a correction review row. Blocked for paid weeks.
  Future<void> reopenForCorrection({
    required String submissionId,
    required String reason,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw const AppException(
        'Correction reason is required.',
        code: 'validation',
      );
    }
    final db = await _db.database;
    try {
      await db.transaction((txn) async {
        final rows = await txn.query(
          'production_submissions',
          where: 'id = ?',
          whereArgs: [submissionId],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw const AppException('Submission not found.', code: 'not_found');
        }
        final sub = ProductionSubmission.fromMap(rows.first);
        if (sub.status == AppConstants.statusPending) {
          throw const AppException(
            'Submission is already pending review.',
            code: 'duplicate_action',
          );
        }
        final paid = await txn.query(
          'payment_records',
          where: 'worker_id = ? AND week_key = ? AND status = ?',
          whereArgs: [sub.workerId, sub.weekKey, AppConstants.statusPaid],
          limit: 1,
        );
        if (paid.isNotEmpty) {
          throw const AppException(
            'This week has already been paid for this worker. Paid-week records cannot be changed.',
            code: 'paid_week_locked',
          );
        }
        final linked = await txn.query(
          'payment_items',
          where: 'submission_id = ?',
          whereArgs: [submissionId],
          limit: 1,
        );
        if (linked.isNotEmpty) {
          throw const AppException(
            'Submission is linked to a payment record and cannot be changed.',
            code: 'paid_week_locked',
          );
        }
        final now = AppUtils.nowIso();
        final updated = await txn.update(
          'production_submissions',
          {
            'status': AppConstants.statusPending,
            'approved_quantity': null,
            'reviewer_note': trimmed,
            'reviewed_at': now,
            'reviewed_by': actor!.id,
          },
          where: 'id = ? AND status = ?',
          whereArgs: [submissionId, sub.status],
        );
        if (updated != 1) {
          throw const AppException(
            'Submission could not be reopened.',
            code: 'duplicate_action',
          );
        }
        await txn.insert('submission_reviews', {
          'id': _uuid.v4(),
          'submission_id': submissionId,
          'action': 'correction_reopen',
          'previous_status': sub.status,
          'new_status': AppConstants.statusPending,
          'submitted_quantity': sub.quantity,
          'approved_quantity': null,
          'reviewer_id': actor.id,
          'reviewer_name': actor.name,
          'note': trimmed,
          'created_at': now,
        });
      });
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not reopen submission.');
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
