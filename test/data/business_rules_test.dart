import 'package:flutter_test/flutter_test.dart';
import 'package:tiruppur_line_manager/core/constants/app_constants.dart';
import 'package:tiruppur_line_manager/core/utils/app_exception.dart';
import 'package:tiruppur_line_manager/data/models/models.dart';
import 'package:tiruppur_line_manager/data/repositories/repositories.dart';
import 'package:tiruppur_line_manager/data/repositories/work_repositories.dart';

import '../helpers/test_db.dart';

void main() {
  late dynamic db;
  late MasterRepository master;
  late OrderRepository orders;
  late SubmissionRepository subs;
  late PaymentRepository payments;

  late AppUser manager;
  late AppUser workerUser;
  late Worker worker;
  late GarmentStyle style;
  late Operation op;
  late String styleOpId;
  late Order order;
  late String assignmentId;
  final workDate = DateTime(2026, 12, 14); // 2026-W51

  Future<void> seed() async {
    master = MasterRepository(db: db);
    orders = OrderRepository(db: db);
    subs = SubmissionRepository(db: db);
    payments = PaymentRepository(db: db);

    manager = AppUser(
      id: 'u-manager',
      name: 'Manager',
      username: 'manager',
      passwordHash: 'x',
      salt: 's',
      role: UserRole.manager,
      isActive: true,
      createdAt: '2026-01-01T00:00:00.000',
    );

    worker = await master.saveWorker(
      actor: manager,
      name: 'Ravi',
      phone: '9999999999',
      skill: 'Sleeve',
    );
    workerUser = AppUser(
      id: 'u-worker',
      name: 'Ravi',
      username: 'ravi',
      passwordHash: 'x',
      salt: 's',
      role: UserRole.worker,
      workerId: worker.id,
      isActive: true,
      createdAt: '2026-01-01T00:00:00.000',
    );

    style = await master.saveStyle(
      actor: manager,
      code: 'ST-100',
      name: 'Round Neck',
    );
    op = await master.saveOperation(
      actor: manager,
      name: 'Sleeve Join',
      defaultRate: 8.0,
    );
    await master.upsertStyleOperation(
      actor: manager,
      styleId: style.id,
      operationId: op.id,
      rate: 10.0,
    );
    final styleOps = await master.listStyleOperations(style.id);
    styleOpId = styleOps.first['id'] as String;

    order = await orders.saveOrder(
      actor: manager,
      orderNo: 'ORD-1',
      customerName: 'ABC',
      styleId: style.id,
      quantity: 500,
      status: AppConstants.statusOpen,
    );
    await orders.addAssignment(
      actor: manager,
      orderId: order.id,
      workerId: worker.id,
      styleOperationId: styleOpId,
      operationId: op.id,
    );
    final assignments = await orders.listAssignments(order.id);
    assignmentId = assignments.first['id'] as String;
  }

  setUp(() async {
    db = await createTestDb();
    await seed();
  });

  tearDown(() async {
    await db.close();
  });

  group('submissions', () {
    test(
      'blocks duplicate active submission for same assignment+date',
      () async {
        await subs.submit(
          actor: workerUser,
          assignmentId: assignmentId,
          workerId: worker.id,
          orderId: order.id,
          operationId: op.id,
          quantity: 50,
          workDate: workDate,
        );

        expect(
          () => subs.submit(
            actor: workerUser,
            assignmentId: assignmentId,
            workerId: worker.id,
            orderId: order.id,
            operationId: op.id,
            quantity: 20,
            workDate: workDate,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.message.toLowerCase(),
              'message',
              contains('already exists'),
            ),
          ),
        );
      },
    );

    test(
      'allows resubmission after rejection for same assignment+date',
      () async {
        await subs.submit(
          actor: workerUser,
          assignmentId: assignmentId,
          workerId: worker.id,
          orderId: order.id,
          operationId: op.id,
          quantity: 50,
          workDate: workDate,
        );
        final pending = await subs.listForReview(
          status: AppConstants.statusPending,
          actor: manager,
        );
        await subs.review(
          actor: manager,
          submissionId: pending.first['id'] as String,
          approve: false,
          note: 'recount',
        );

        // rejected should not block a new submission
        await subs.submit(
          actor: workerUser,
          assignmentId: assignmentId,
          workerId: worker.id,
          orderId: order.id,
          operationId: op.id,
          quantity: 45,
          workDate: workDate,
        );
        final all = await subs.listForWorker(worker.id, actor: workerUser);
        expect(all.length, 2);
        expect(
          all.where((r) => r['status'] == AppConstants.statusRejected).length,
          1,
        );
        expect(
          all.where((r) => r['status'] == AppConstants.statusPending).length,
          1,
        );
      },
    );
  });

  group('approvals', () {
    test('validates approved quantity and status', () async {
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 50,
        workDate: workDate,
      );
      final pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      final id = pending.first['id'] as String;

      await expectLater(
        () => subs.review(
          actor: manager,
          submissionId: id,
          approve: true,
          approvedQuantity: 0,
        ),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        () => subs.review(
          actor: manager,
          submissionId: id,
          approve: true,
          approvedQuantity: 51,
        ),
        throwsA(isA<AppException>()),
      );

      await subs.review(
        actor: manager,
        submissionId: id,
        approve: true,
        approvedQuantity: 40,
      );
      final reviewed = await subs.listForReview(
        status: AppConstants.statusApproved,
        actor: manager,
      );
      expect(reviewed.single['approved_quantity'], 40);

      // cannot review again
      await expectLater(
        () => subs.review(
          actor: manager,
          submissionId: id,
          approve: false,
          note: 'duplicate',
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message.toLowerCase(),
            'msg',
            contains('only pending'),
          ),
        ),
      );
    });
  });

  group('earnings and rate snapshot', () {
    test('uses approved quantity x rate snapshot and preserves snapshot after rate change', () async {
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 50,
        workDate: workDate,
      );
      final pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      await subs.review(
        actor: manager,
        submissionId: pending.first['id'] as String,
        approve: true,
        approvedQuantity: 40,
      );

      // Change style-operation rate AFTER approval; snapshot must remain 10.0
      await master.upsertStyleOperation(
        actor: manager,
        styleId: style.id,
        operationId: op.id,
        rate: 99.0,
      );

      final summaries = await payments.weeklySummaries(
        weekKey: '2026-W51',
        actor: manager,
      );
      expect(summaries.length, 1);
      expect(summaries.single['approved_pieces'], 40);
      expect((summaries.single['gross_amount'] as num).toDouble(), 400.0);

      final summary = await payments.workerEarningsSummary(
        worker.id,
        actor: manager,
      );
      expect((summary['approved_amount'] as num).toDouble(), 400.0);
      expect((summary['approved_pieces'] as num).toInt(), 40);
    });
  });

  group('payments', () {
    test('prevents double payment / duplicate linking and keeps record immutable after paid', () async {
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 50,
        workDate: workDate,
      );
      final pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      final subId = pending.first['id'] as String;
      await subs.review(
        actor: manager,
        submissionId: subId,
        approve: true,
        approvedQuantity: 40,
      );

      final rec1 = await payments.generateOrRefreshRecord(
        actor: manager,
        workerId: worker.id,
        weekKey: '2026-W51',
      );
      expect((rec1['gross_amount'] as num).toDouble(), 400.0);
      expect(rec1['status'], AppConstants.statusUnpaid);

      // Refresh should not duplicate items/amount
      final rec2 = await payments.generateOrRefreshRecord(
        actor: manager,
        workerId: worker.id,
        weekKey: '2026-W51',
      );
      expect((rec2['gross_amount'] as num).toDouble(), 400.0);
      expect(rec2['id'], rec1['id']);

      await payments.markPaid(rec1['id'] as String, actor: manager);
      final paid = await payments.getPaymentRecord(
        worker.id,
        '2026-W51',
        actor: manager,
      );
      expect(paid!['status'], AppConstants.statusPaid);
      final paidAmount = (paid['gross_amount'] as num).toDouble();

      // Mark paid again is idempotent
      await payments.markPaid(rec1['id'] as String, actor: manager);
      final paidAgain = await payments.getPaymentRecord(
        worker.id,
        '2026-W51',
        actor: manager,
      );
      expect((paidAgain!['gross_amount'] as num).toDouble(), paidAmount);
      expect(paidAgain['status'], AppConstants.statusPaid);

      // Refresh after paid must NOT mutate record
      final afterRefresh = await payments.generateOrRefreshRecord(
        actor: manager,
        workerId: worker.id,
        weekKey: '2026-W51',
      );
      expect(afterRefresh['status'], AppConstants.statusPaid);
      expect((afterRefresh['gross_amount'] as num).toDouble(), paidAmount);

      // No duplicate payment_items rows
      final rawDb = await db.database;
      final items = await rawDb.query(
        'payment_items',
        where: 'submission_id = ?',
        whereArgs: [subId],
      );
      expect(items.length, 1);
    });

    test('post-paid-week approval is blocked (safe policy)', () async {
      // Approve and pay week
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 10,
        workDate: workDate,
      );
      var pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      await subs.review(
        actor: manager,
        submissionId: pending.first['id'] as String,
        approve: true,
        approvedQuantity: 10,
      );
      final rec = await payments.generateOrRefreshRecord(
        actor: manager,
        workerId: worker.id,
        weekKey: '2026-W51',
      );
      await payments.markPaid(rec['id'] as String, actor: manager);

      // New submission in same week (different date) remains pending, but approval must be blocked
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 5,
        workDate: DateTime(2026, 12, 15),
      );
      pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      expect(pending.length, 1);
      await expectLater(
        () => subs.review(
          actor: manager,
          submissionId: pending.first['id'] as String,
          approve: true,
          approvedQuantity: 5,
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message.toLowerCase(),
            'msg',
            contains('already been paid'),
          ),
        ),
      );

      // Paid record remains immutable
      final paid = await payments.getPaymentRecord(
        worker.id,
        '2026-W51',
        actor: manager,
      );
      expect(paid!['status'], AppConstants.statusPaid);
      expect((paid['gross_amount'] as num).toDouble(), 100.0);
    });
  });

  group('authz / ownership guards', () {
    test('worker cannot access another worker data and cannot perform manager actions', () async {
      // another worker
      final worker2 = await master.saveWorker(actor: manager, name: 'Kumar');
      final worker2User = AppUser(
        id: 'u-worker2',
        name: 'Kumar',
        username: 'kumar',
        passwordHash: 'x',
        salt: 's',
        role: UserRole.worker,
        workerId: worker2.id,
        isActive: true,
        createdAt: '2026-01-01T00:00:00.000',
      );

      await expectLater(
        () => subs.listForWorker(worker.id, actor: worker2User),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        () => payments.workerEarningsSummary(worker.id, actor: worker2User),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        () => orders.saveOrder(
          actor: worker2User,
          orderNo: 'ORD-X',
          customerName: 'X',
          styleId: style.id,
          quantity: 1,
          status: AppConstants.statusOpen,
        ),
        throwsA(isA<AppException>()),
      );
    });

    test('manager can read worker-owned data (support use)', () async {
      final rows = await subs.listForWorker(worker.id, actor: manager);
      expect(rows, isEmpty);
    });
  });

  group('friendly constraint errors', () {
    test('duplicate order number returns friendly message', () async {
      await expectLater(
        () => orders.saveOrder(
          actor: manager,
          orderNo: 'ORD-1',
          customerName: 'Another',
          styleId: style.id,
          quantity: 10,
          status: AppConstants.statusOpen,
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'msg',
            contains('Order number already exists'),
          ),
        ),
      );
    });
  });

  group('approval workflow (phase 7)', () {
    test('requires rejection reason and records review history', () async {
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 20,
        workDate: workDate,
      );
      final pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      final subId = pending.first['id'] as String;

      await expectLater(
        () => subs.review(
          actor: manager,
          submissionId: subId,
          approve: false,
          note: '   ',
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message.toLowerCase(),
            'msg',
            contains('reason is required'),
          ),
        ),
      );

      await subs.review(
        actor: manager,
        submissionId: subId,
        approve: false,
        note: 'Wrong count',
      );
      final reviewed = await subs.listForReview(
        status: AppConstants.statusRejected,
        actor: manager,
      );
      expect(reviewed.single['reviewer_note'], 'Wrong count');
      expect(reviewed.single['reviewer_note'], 'Wrong count');

      final history = await subs.listReviewHistory(subId, actor: manager);
      expect(history.length, 1);
      expect(history.single['action'], 'reject');
      expect(history.single['reviewer_name'], 'Manager');
      expect(history.single['submitted_quantity'], 20);
      expect(history.single['note'], 'Wrong count');
    });

    test(
      'blocks duplicate review, non-manager, and paid-week correction',
      () async {
        await subs.submit(
          actor: workerUser,
          assignmentId: assignmentId,
          workerId: worker.id,
          orderId: order.id,
          operationId: op.id,
          quantity: 10,
          workDate: workDate,
        );
        var pending = await subs.listForReview(
          status: AppConstants.statusPending,
          actor: manager,
        );
        final subId = pending.first['id'] as String;

        await expectLater(
          () => subs.review(
            actor: workerUser,
            submissionId: subId,
            approve: true,
            approvedQuantity: 10,
          ),
          throwsA(isA<AppException>()),
        );

        await subs.review(
          actor: manager,
          submissionId: subId,
          approve: true,
          approvedQuantity: 8,
        );
        await expectLater(
          () => subs.review(
            actor: manager,
            submissionId: subId,
            approve: true,
            approvedQuantity: 8,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.message.toLowerCase(),
              'msg',
              contains('only pending'),
            ),
          ),
        );

        final rec = await payments.generateOrRefreshRecord(
          actor: manager,
          workerId: worker.id,
          weekKey: '2026-W51',
        );
        await payments.markPaid(rec['id'] as String, actor: manager);
        await expectLater(
          () => subs.reopenForCorrection(
            submissionId: subId,
            reason: 'Need recount',
            actor: manager,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.message.toLowerCase(),
              'msg',
              contains('paid-week'),
            ),
          ),
        );
      },
    );

    test('safe correction reopens without overwriting history and supports re-approval', () async {
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 15,
        workDate: workDate,
      );
      var pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      final subId = pending.first['id'] as String;
      await subs.review(
        actor: manager,
        submissionId: subId,
        approve: false,
        note: 'Count mismatch',
      );
      await subs.reopenForCorrection(
        submissionId: subId,
        reason: 'Recounted on floor',
        actor: manager,
      );

      pending = await subs.listForReview(
        status: AppConstants.statusPending,
        actor: manager,
      );
      expect(pending.single['id'], subId);
      expect(pending.single['reviewer_note'], 'Recounted on floor');

      await subs.review(
        actor: manager,
        submissionId: subId,
        approve: true,
        approvedQuantity: 14,
        note: 'Verified',
      );
      final history = await subs.listReviewHistory(subId, actor: manager);
      expect(history.length, 3);
      expect(
        history.map((e) => e['action']).toSet(),
        containsAll(['reject', 'correction_reopen', 'approve']),
      );
      // original rejection note preserved in history
      expect(
        history.any(
          (e) => e['action'] == 'reject' && e['note'] == 'Count mismatch',
        ),
        isTrue,
      );
    });

    test('filters by worker/order/style/operation/date/week', () async {
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: op.id,
        quantity: 12,
        workDate: workDate,
      );
      final rows = await subs.listForReview(
        actor: manager,
        weekKey: '2026-W51',
        workerId: worker.id,
        orderId: order.id,
        styleId: style.id,
        operationId: op.id,
        date: '2026-12-14',
      );
      expect(rows.length, 1);
      final none = await subs.listForReview(actor: manager, date: '2026-12-17');
      expect(none, isEmpty);
    });
  });
}
