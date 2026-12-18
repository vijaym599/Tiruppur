import 'package:flutter_test/flutter_test.dart';
import 'package:tiruppur_line_manager/core/constants/app_constants.dart';
import 'package:tiruppur_line_manager/core/utils/app_exception.dart';
import 'package:tiruppur_line_manager/data/database/app_database.dart';
import 'package:tiruppur_line_manager/data/models/models.dart';
import 'package:tiruppur_line_manager/data/repositories/repositories.dart';
import 'package:tiruppur_line_manager/data/repositories/work_repositories.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late MasterRepository master;
  late OrderRepository orders;
  late SubmissionRepository subs;

  late AppUser manager;
  late AppUser workerUser;
  late AppUser otherWorkerUser;
  late Worker worker;
  late Worker otherWorker;
  late GarmentStyle style;
  late GarmentStyle otherStyle;
  late Operation shoulder;
  late Operation neckRib;
  late String shoulderStyleOpId;
  late String neckStyleOpId;
  late Order order;

  final dayOne = DateTime(2026, 12, 14);
  final dayTwo = DateTime(2026, 12, 15);

  AppUser makeUser(
    String id,
    String name,
    String username, {
    String? workerId,
  }) {
    return AppUser(
      id: id,
      name: name,
      username: username,
      passwordHash: 'x',
      salt: 's',
      role: workerId == null ? UserRole.manager : UserRole.worker,
      workerId: workerId,
      isActive: true,
      createdAt: '2026-01-01T00:00:00.000',
    );
  }

  setUp(() async {
    db = await createTestDb();
    master = MasterRepository(db: db);
    orders = OrderRepository(db: db);
    subs = SubmissionRepository(db: db);

    manager = makeUser('u-manager', 'Manager', 'manager');
    worker = await master.saveWorker(
      actor: manager,
      name: 'Ravi',
      phone: '9999999999',
      skill: 'Shoulder joining',
    );
    otherWorker = await master.saveWorker(actor: manager, name: 'Kumar');
    workerUser = makeUser('u-worker', 'Ravi', 'ravi', workerId: worker.id);
    otherWorkerUser = makeUser(
      'u-worker-2',
      'Kumar',
      'kumar',
      workerId: otherWorker.id,
    );

    style = await master.saveStyle(
      actor: manager,
      code: 'ST-5A',
      name: 'Round Neck Baniyan',
    );
    otherStyle = await master.saveStyle(
      actor: manager,
      code: 'ST-5B',
      name: 'Sleeve Less Baniyan',
    );
    shoulder = await master.saveOperation(
      actor: manager,
      name: 'Shoulder joining',
      defaultRate: 5,
    );
    neckRib = await master.saveOperation(
      actor: manager,
      name: 'Neck rib attachment',
      defaultRate: 4,
    );
    await master.upsertStyleOperation(
      actor: manager,
      styleId: style.id,
      operationId: shoulder.id,
      rate: 10,
    );
    await master.upsertStyleOperation(
      actor: manager,
      styleId: style.id,
      operationId: neckRib.id,
      rate: 12,
    );
    await master.upsertStyleOperation(
      actor: manager,
      styleId: otherStyle.id,
      operationId: shoulder.id,
      rate: 99,
    );

    final styleOps = await master.listStyleOperations(style.id);
    shoulderStyleOpId =
        styleOps.firstWhere((r) => r['operation_id'] == shoulder.id)['id']
            as String;
    neckStyleOpId =
        styleOps.firstWhere((r) => r['operation_id'] == neckRib.id)['id']
            as String;

    order = await orders.saveOrder(
      actor: manager,
      orderNo: 'ORD-5',
      customerName: 'ABC Mills',
      styleId: style.id,
      quantity: 100,
      status: AppConstants.statusOpen,
      dueDate: '2026-12-31',
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> assign({
    String? workerId,
    String? styleOpId,
    String? operationId,
    String? orderId,
  }) async {
    final wid = workerId ?? worker.id;
    final soid = styleOpId ?? shoulderStyleOpId;
    final oid = operationId ?? shoulder.id;
    await orders.addAssignment(
      actor: manager,
      orderId: orderId ?? order.id,
      workerId: wid,
      styleOperationId: soid,
      operationId: oid,
    );
    final rows = await orders.listAssignments(orderId ?? order.id);
    return rows.firstWhere(
          (r) => r['worker_id'] == wid && r['style_operation_id'] == soid,
        )['id']
        as String;
  }

  Future<void> submitPieces(
    String assignmentId,
    AppUser actor,
    Worker who,
    int quantity,
    DateTime date, {
    String? operationId,
    String? orderId,
  }) {
    return subs.submit(
      actor: actor,
      assignmentId: assignmentId,
      workerId: who.id,
      orderId: orderId ?? order.id,
      operationId: operationId ?? shoulder.id,
      quantity: quantity,
      workDate: date,
    );
  }

  group('production orders', () {
    test(
      'validates fields, quantities, status and duplicate order numbers',
      () async {
        await expectLater(
          () => orders.saveOrder(
            actor: manager,
            orderNo: '  ',
            customerName: 'ABC',
            styleId: style.id,
            quantity: 10,
            status: AppConstants.statusOpen,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_order_no',
            ),
          ),
        );
        await expectLater(
          () => orders.saveOrder(
            actor: manager,
            orderNo: 'ORD-9',
            customerName: ' ',
            styleId: style.id,
            quantity: 10,
            status: AppConstants.statusOpen,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_customer',
            ),
          ),
        );
        await expectLater(
          () => orders.saveOrder(
            actor: manager,
            orderNo: 'ORD-9',
            customerName: 'ABC',
            styleId: style.id,
            quantity: 0,
            status: AppConstants.statusOpen,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_quantity',
            ),
          ),
        );
        await expectLater(
          () => orders.saveOrder(
            actor: manager,
            orderNo: 'ORD-9',
            customerName: 'ABC',
            styleId: style.id,
            quantity: 10,
            status: 'draft',
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'invalid_status'),
          ),
        );
        await expectLater(
          () => orders.saveOrder(
            actor: manager,
            orderNo: 'ORD-9',
            customerName: 'ABC',
            styleId: style.id,
            quantity: 10,
            status: AppConstants.statusOpen,
            dueDate: '31/12/2026',
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_due_date',
            ),
          ),
        );
        await expectLater(
          () => orders.saveOrder(
            actor: manager,
            orderNo: ' ord-5 ',
            customerName: 'ABC',
            styleId: style.id,
            quantity: 10,
            status: AppConstants.statusOpen,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'duplicate_order',
            ),
          ),
        );
        await expectLater(
          () => orders.saveOrder(
            actor: manager,
            orderNo: 'ORD-9',
            customerName: 'ABC',
            styleId: 'missing-style',
            quantity: 10,
            status: AppConstants.statusOpen,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'not_found'),
          ),
        );
      },
    );

    test('edits details but locks identity after production history', () async {
      final edited = await orders.saveOrder(
        actor: manager,
        id: order.id,
        orderNo: order.orderNo,
        customerName: 'ABC Mills Ltd',
        styleId: style.id,
        quantity: order.quantity,
        status: AppConstants.statusOpen,
        dueDate: '2027-01-05',
      );
      expect(edited.customerName, 'ABC Mills Ltd');
      expect(edited.dueDate, '2027-01-05');

      final assignmentId = await assign();
      await submitPieces(assignmentId, workerUser, worker, 10, dayOne);
      expect(await orders.orderHasHistory(order.id), isTrue);

      await expectLater(
        () => orders.saveOrder(
          actor: manager,
          id: order.id,
          orderNo: 'ORD-5-CHANGED',
          customerName: order.customerName,
          styleId: style.id,
          quantity: order.quantity,
          status: AppConstants.statusOpen,
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            'order_history_locked',
          ),
        ),
      );
      await expectLater(
        () => orders.saveOrder(
          actor: manager,
          id: order.id,
          orderNo: order.orderNo,
          customerName: order.customerName,
          styleId: otherStyle.id,
          quantity: order.quantity,
          status: AppConstants.statusOpen,
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            'order_history_locked',
          ),
        ),
      );
      await expectLater(
        () => orders.saveOrder(
          actor: manager,
          id: order.id,
          orderNo: order.orderNo,
          customerName: order.customerName,
          styleId: style.id,
          quantity: 120,
          status: AppConstants.statusOpen,
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            'order_history_locked',
          ),
        ),
      );

      final closed = await orders.saveOrder(
        actor: manager,
        id: order.id,
        orderNo: order.orderNo,
        customerName: 'ABC Mills Ltd',
        styleId: style.id,
        quantity: order.quantity,
        status: AppConstants.statusClosed,
        dueDate: order.dueDate,
      );
      expect(closed.status, AppConstants.statusClosed);
      final submissionRows = await subs.listForWorker(
        worker.id,
        actor: workerUser,
      );
      expect(submissionRows.length, 1);
    });

    test('filters by status, style, search and due date', () async {
      final second = await orders.saveOrder(
        actor: manager,
        orderNo: 'ORD-5B',
        customerName: 'XYZ Fabrics',
        styleId: otherStyle.id,
        quantity: 50,
        status: AppConstants.statusOpen,
        dueDate: '2027-01-10',
      );
      await orders.setOrderStatus(
        order.id,
        AppConstants.statusClosed,
        actor: manager,
      );

      expect(
        (await orders.listOrders(status: AppConstants.statusOpen))
            .map((r) => r['id']),
        [second.id],
      );
      expect(
        (await orders.listOrders(styleId: otherStyle.id)).map((r) => r['id']),
        [second.id],
      );
      expect((await orders.listOrders(search: ' xyz ')).map((r) => r['id']), [
        second.id,
      ]);
      expect(
        (await orders.listOrders(dueFrom: '2027-01-01')).map((r) => r['id']),
        [second.id],
      );
      expect(
        (await orders.listOrders(dueTo: '2026-12-31')).map((r) => r['id']),
        [order.id],
      );
      expect((await orders.listOrders()).length, 2);
    });

    test(
      'status transitions are safe and closing blocks new assignments',
      () async {
        await orders.setOrderStatus(
          order.id,
          AppConstants.statusClosed,
          actor: manager,
        );
        await expectLater(
          () => assign(),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'order_closed'),
          ),
        );
        await expectLater(
          () => orders.setOrderStatus(order.id, 'draft', actor: manager),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'invalid_status'),
          ),
        );
        await orders.setOrderStatus(
          order.id,
          AppConstants.statusOpen,
          actor: manager,
        );
        await assign();
        expect((await orders.listAssignments(order.id)).length, 1);
      },
    );
  });

  group('worker assignments', () {
    test(
      'supports multiple operations and workers with rate snapshots',
      () async {
        final firstId = await assign(workerId: worker.id);
        final secondId = await assign(
          workerId: otherWorker.id,
          styleOpId: neckStyleOpId,
          operationId: neckRib.id,
        );
        var rows = await orders.listAssignments(order.id);
        expect(rows.length, 2);
        expect(
          rows.firstWhere((r) => r['id'] == firstId)['rate_snapshot'],
          10.0,
        );
        expect(
          rows.firstWhere((r) => r['id'] == secondId)['rate_snapshot'],
          12.0,
        );

        await master.upsertStyleOperation(
          actor: manager,
          styleId: style.id,
          operationId: shoulder.id,
          rate: 18,
        );
        rows = await orders.listAssignments(order.id);
        expect(
          rows.firstWhere((r) => r['id'] == firstId)['rate_snapshot'],
          10.0,
          reason: 'existing snapshot must not change',
        );

        await assign(
          workerId: otherWorker.id,
          styleOpId: shoulderStyleOpId,
          operationId: shoulder.id,
        );
        rows = await orders.listAssignments(order.id);
        expect(
          rows.firstWhere(
            (r) =>
                r['worker_id'] == otherWorker.id &&
                r['operation_id'] == shoulder.id,
          )['rate_snapshot'],
          18.0,
          reason: 'new assignment uses the latest rate',
        );
      },
    );

    test(
      'prevents duplicates and invalid worker/operation combinations',
      () async {
        await assign();
        await expectLater(
          () => assign(),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'duplicate_assignment',
            ),
          ),
        );
        await expectLater(
          () => assign(styleOpId: shoulderStyleOpId, operationId: neckRib.id),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_assignment',
            ),
          ),
        );
        final wrongStyleOps = await master.listStyleOperations(otherStyle.id);
        final wrongStyleOpId = wrongStyleOps.first['id'] as String;
        await expectLater(
          () => assign(
            workerId: otherWorker.id,
            styleOpId: wrongStyleOpId,
            operationId: shoulder.id,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_assignment',
            ),
          ),
        );

        await master.setWorkerActive(
          worker.id,
          actor: manager,
          isActive: false,
        );
        await expectLater(
          () => assign(
            workerId: worker.id,
            styleOpId: neckStyleOpId,
            operationId: neckRib.id,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_assignment',
            ),
          ),
        );

        await master.saveOperation(
          actor: manager,
          id: neckRib.id,
          name: neckRib.name,
          defaultRate: neckRib.defaultRate,
          isActive: false,
        );
        await expectLater(
          () => assign(
            workerId: otherWorker.id,
            styleOpId: neckStyleOpId,
            operationId: neckRib.id,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_assignment',
            ),
          ),
        );
      },
    );

    test(
      'status changes preserve submissions and removal is guarded',
      () async {
        final withHistory = await assign();
        await submitPieces(withHistory, workerUser, worker, 10, dayOne);
        final pending = await subs.listForReview(
          status: AppConstants.statusPending,
          actor: manager,
        );
        await subs.review(
          actor: manager,
          submissionId: pending.first['id'] as String,
          approve: true,
          approvedQuantity: 8,
        );

        await orders.setAssignmentStatus(
          withHistory,
          AppConstants.statusInactive,
          actor: manager,
        );
        final after = await orders.listAssignments(order.id);
        final row = after.firstWhere((r) => r['id'] == withHistory);
        expect(row['status'], AppConstants.statusInactive);
        expect(row['rate_snapshot'], 10.0);
        final submissions = await subs.listForWorker(
          worker.id,
          actor: workerUser,
        );
        expect(submissions.length, 1);
        expect(submissions.first['status'], AppConstants.statusApproved);
        expect(submissions.first['approved_quantity'], 8);

        await expectLater(
          () => orders.removeAssignment(withHistory, actor: manager),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'assignment_in_use',
            ),
          ),
        );

        final withoutHistory = await assign(
          workerId: otherWorker.id,
          styleOpId: neckStyleOpId,
          operationId: neckRib.id,
        );
        await orders.removeAssignment(withoutHistory, actor: manager);
        expect(
          (await orders.listAssignments(order.id))
              .where((r) => r['id'] == withoutHistory),
          isEmpty,
        );
      },
    );
  });

  group('production tracking', () {
    test(
      'separates assigned, submitted, approved and pending quantities',
      () async {
        final assignmentId = await assign();
        await submitPieces(assignmentId, workerUser, worker, 10, dayOne);
        await submitPieces(assignmentId, workerUser, worker, 5, dayTwo);
        final pending = await subs.listForReview(
          status: AppConstants.statusPending,
          actor: manager,
        );
        await subs.review(
          actor: manager,
          submissionId:
              pending.firstWhere((r) => r['work_date'] == '2026-12-14')['id']
                  as String,
          approve: true,
          approvedQuantity: 8,
        );

        final progress = await orders.orderProgress(order.id);
        expect(progress['order_quantity'], 100);
        expect(progress['assigned_pieces'], 100);
        expect(progress['submitted_pieces'], 15);
        expect(progress['approved_pieces'], 8);
        expect(progress['pending_pieces'], 5);

        final operations = (progress['operations'] as List)
            .cast<Map<String, Object?>>();
        final shoulderRow = operations.single;
        expect(shoulderRow['assigned_pieces'], 100);
        expect(shoulderRow['submitted_pieces'], 15);
        expect(shoulderRow['approved_pieces'], 8);
        expect(shoulderRow['pending_pieces'], 5);

        final workers = (progress['workers'] as List)
            .cast<Map<String, Object?>>();
        expect(workers.single['exact_assigned_pieces'], 100);
        expect(workers.single['submitted_pieces'], 15);
        expect(workers.single['approved_pieces'], 8);
        expect(workers.single['pending_pieces'], 5);

        final listRow = (await orders.listOrders()).single;
        expect(listRow['submitted_pieces'], 15);
        expect(listRow['approved_pieces'], 8);
        expect(listRow['pending_pieces'], 5);
      },
    );

    test('enforces the order quantity limit across multiple workers', () async {
      final first = await assign(workerId: worker.id);
      final second = await assign(workerId: otherWorker.id);
      await submitPieces(first, workerUser, worker, 60, dayOne);
      await expectLater(
        () => submitPieces(second, otherWorkerUser, otherWorker, 50, dayTwo),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            'quantity_exceeded',
          ),
        ),
      );
      await submitPieces(second, otherWorkerUser, otherWorker, 40, dayTwo);
      final progress = await orders.orderProgress(order.id);
      expect(progress['submitted_pieces'], 100);
      expect(
        (progress['operations'] as List)
            .cast<Map<String, Object?>>()
            .single['assigned_pieces'],
        100,
      );
      final workers = (progress['workers'] as List)
          .cast<Map<String, Object?>>();
      expect(
        workers.firstWhere(
          (r) => r['worker_id'] == worker.id,
        )['exact_assigned_pieces'],
        0,
        reason: 'shared operations must not be assigned twice',
      );
      expect(
        workers.firstWhere(
          (r) => r['worker_id'] == worker.id,
        )['shared_operation_count'],
        1,
      );
    });

    test(
      'rejects submissions for inactive assignments and closed orders',
      () async {
        final assignmentId = await assign();
        await orders.setAssignmentStatus(
          assignmentId,
          AppConstants.statusInactive,
          actor: manager,
        );
        await expectLater(
          () => submitPieces(assignmentId, workerUser, worker, 5, dayOne),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'assignment_inactive',
            ),
          ),
        );
        await orders.setAssignmentStatus(
          assignmentId,
          AppConstants.statusActive,
          actor: manager,
        );
        await expectLater(
          () => submitPieces(
            assignmentId,
            workerUser,
            worker,
            5,
            dayOne,
            operationId: neckRib.id,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'invalid_assignment',
            ),
          ),
        );
        await orders.setOrderStatus(
          order.id,
          AppConstants.statusClosed,
          actor: manager,
        );
        await expectLater(
          () => submitPieces(assignmentId, workerUser, worker, 5, dayOne),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'order_closed'),
          ),
        );
      },
    );
  });

  group('authorization', () {
    test(
      'workers cannot manage orders, assignments or production review',
      () async {
        await expectLater(
          () => orders.saveOrder(
            actor: workerUser,
            orderNo: 'ORD-9',
            customerName: 'ABC',
            styleId: style.id,
            quantity: 10,
            status: AppConstants.statusOpen,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => orders.setOrderStatus(
            order.id,
            AppConstants.statusClosed,
            actor: workerUser,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => orders.addAssignment(
            actor: workerUser,
            orderId: order.id,
            workerId: worker.id,
            styleOperationId: shoulderStyleOpId,
            operationId: shoulder.id,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        final assignmentId = await assign();
        await expectLater(
          () => orders.setAssignmentStatus(
            assignmentId,
            AppConstants.statusInactive,
            actor: workerUser,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => orders.removeAssignment(assignmentId, actor: workerUser),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => submitPieces(assignmentId, otherWorkerUser, worker, 5, dayOne),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'ownership'),
          ),
        );
      },
    );
  });
}
