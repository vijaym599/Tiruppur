import 'package:flutter_test/flutter_test.dart';
import 'package:tiruppur_line_manager/core/constants/app_constants.dart';
import 'package:tiruppur_line_manager/core/utils/app_exception.dart';
import 'package:tiruppur_line_manager/core/utils/app_utils.dart';
import 'package:tiruppur_line_manager/data/database/app_database.dart';
import 'package:tiruppur_line_manager/data/models/models.dart';
import 'package:tiruppur_line_manager/data/repositories/repositories.dart';
import 'package:tiruppur_line_manager/data/repositories/work_repositories.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late MasterRepository master;
  late AuthRepository auth;
  late OrderRepository orders;
  late SubmissionRepository subs;
  late PaymentRepository payments;

  late AppUser manager;
  late AppUser workerUser;
  late AppUser otherWorkerUser;
  late Worker worker;
  late Worker otherWorker;
  late GarmentStyle style;
  late Operation operation;
  late String styleOpId;
  late Order order;

  final workDate = DateTime(2026, 12, 14);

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
    auth = AuthRepository(db: db);
    orders = OrderRepository(db: db);
    subs = SubmissionRepository(db: db);
    payments = PaymentRepository(db: db);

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
      code: 'ST-4A',
      name: 'Round Neck Baniyan',
    );
    operation = await master.saveOperation(
      actor: manager,
      name: 'Shoulder joining',
      defaultRate: 8,
    );
    await master.upsertStyleOperation(
      actor: manager,
      styleId: style.id,
      operationId: operation.id,
      rate: 12,
    );
    styleOpId =
        (await master.listStyleOperations(style.id)).first['id'] as String;
    order = await orders.saveOrder(
      actor: manager,
      orderNo: 'PHASE4-1',
      customerName: 'ABC Mills',
      styleId: style.id,
      quantity: 500,
      status: AppConstants.statusOpen,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> assignCurrentWorker() async {
    await orders.addAssignment(
      actor: manager,
      orderId: order.id,
      workerId: worker.id,
      styleOperationId: styleOpId,
      operationId: operation.id,
    );
    return (await orders.listAssignments(order.id)).first['id'] as String;
  }

  group('worker management', () {
    test('create, edit and deactivate preserve historical earnings', () async {
      final edited = await master.saveWorker(
        actor: manager,
        id: worker.id,
        name: 'Ravi Kumar',
        phone: '9876543210',
        skill: 'Neck rib attachment',
      );
      expect(edited.name, 'Ravi Kumar');
      expect(edited.phone, '9876543210');

      final assignmentId = await assignCurrentWorker();
      await subs.submit(
        actor: workerUser,
        assignmentId: assignmentId,
        workerId: worker.id,
        orderId: order.id,
        operationId: operation.id,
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
      final weekKey = AppUtils.weekKey(workDate);
      await payments.generateOrRefreshRecord(
        actor: manager,
        workerId: worker.id,
        weekKey: weekKey,
      );

      final deactivated = await master.setWorkerActive(
        worker.id,
        actor: manager,
        isActive: false,
      );
      expect(deactivated.isActive, false);

      final stored = await master.getWorker(worker.id, actor: manager);
      expect(stored!.isActive, false);
      final payment = await payments.getPaymentRecord(
        worker.id,
        weekKey,
        actor: manager,
      );
      expect(payment, isNotNull);
      final summary = await payments.workerEarningsSummary(
        worker.id,
        actor: manager,
      );
      expect((summary['approved_amount'] as num).toDouble(), 480.0);
      expect((summary['approved_pieces'] as num).toInt(), 40);
    });

    test('rejects duplicate and invalid worker records', () async {
      await expectLater(
        () => master.saveWorker(actor: manager, name: '  RAVI  '),
        throwsA(
          isA<AppException>().having((e) => e.code, 'code', 'duplicate_worker'),
        ),
      );
      await expectLater(
        () => master.saveWorker(actor: manager, name: '   '),
        throwsA(
          isA<AppException>().having((e) => e.code, 'code', 'invalid_name'),
        ),
      );
      await expectLater(
        () =>
            master.saveWorker(actor: manager, name: 'New Worker', phone: '123'),
        throwsA(
          isA<AppException>().having((e) => e.code, 'code', 'invalid_phone'),
        ),
      );
      await expectLater(
        () => master.saveWorker(actor: workerUser, name: 'Unauthorized'),
        throwsA(
          isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
        ),
      );
    });
  });

  group('stitching operations', () {
    test(
      'validates names and rates and supports reusable baniyan operations',
      () async {
        await expectLater(
          () =>
              master.saveOperation(actor: manager, name: '   ', defaultRate: 1),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'invalid_name'),
          ),
        );
        await expectLater(
          () => master.saveOperation(
            actor: manager,
            name: 'Negative rate',
            defaultRate: -1,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'invalid_rate'),
          ),
        );
        await expectLater(
          () => master.saveOperation(
            actor: manager,
            name: 'NaN rate',
            defaultRate: double.nan,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'invalid_rate'),
          ),
        );
        await expectLater(
          () => master.saveOperation(
            actor: manager,
            name: ' SHOULDER JOINING ',
            defaultRate: 8,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'duplicate_operation',
            ),
          ),
        );

        for (final name in const [
          'Neck rib attachment',
          'Armhole stitching',
          'Bottom hemming',
          'Side stitching',
        ]) {
          await master.saveOperation(
            actor: manager,
            name: name,
            defaultRate: 5,
          );
        }
        final names = (await master.listOperations())
            .map((o) => o.name)
            .toList();
        expect(names, contains('Neck rib attachment'));
        expect(names, contains('Armhole stitching'));
        expect(names, contains('Bottom hemming'));
        expect(names, contains('Side stitching'));
      },
    );

    test(
      'guards referenced operations and keeps deactivated records',
      () async {
        await assignCurrentWorker();

        await expectLater(
          () => master.deleteOperation(operation.id, actor: manager),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'operation_in_use',
            ),
          ),
        );
        await expectLater(
          () => master.saveOperation(
            actor: manager,
            id: operation.id,
            name: 'Renamed operation',
            defaultRate: 8,
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'operation_in_use',
            ),
          ),
        );

        final unused = await master.saveOperation(
          actor: manager,
          name: 'Unused trim',
          defaultRate: 3,
        );
        await master.deleteOperation(unused.id, actor: manager);
        expect(
          (await master.listOperations()).where((o) => o.id == unused.id),
          isEmpty,
        );

        final deactivated = await master.saveOperation(
          actor: manager,
          id: operation.id,
          name: operation.name,
          defaultRate: 9,
          isActive: false,
        );
        expect(deactivated.isActive, false);
        expect(
          (await master.listOperations()).map((o) => o.id),
          contains(operation.id),
        );
      },
    );
  });

  group('style-wise operation rates', () {
    test(
      'maps rates and snapshots the latest rate for new assignments',
      () async {
        final firstAssignmentId = await assignCurrentWorker();
        final before = await orders.listAssignments(order.id);
        expect(
          (before.first['rate_snapshot'] as num).toDouble(),
          12.0,
          reason: 'first assignment uses the mapped rate',
        );

        await master.upsertStyleOperation(
          actor: manager,
          styleId: style.id,
          operationId: operation.id,
          rate: 15,
        );
        final afterUpdate = await orders.listAssignments(order.id);
        expect(
          (afterUpdate.firstWhere(
                    (r) => r['id'] == firstAssignmentId,
                  )['rate_snapshot']
                  as num)
              .toDouble(),
          12.0,
          reason: 'existing assignment snapshot is immutable',
        );

        await orders.addAssignment(
          actor: manager,
          orderId: order.id,
          workerId: otherWorker.id,
          styleOperationId: styleOpId,
          operationId: operation.id,
        );
        final afterNewAssignment = await orders.listAssignments(order.id);
        expect(
          (afterNewAssignment.firstWhere(
                    (r) => r['worker_id'] == otherWorker.id,
                  )['rate_snapshot']
                  as num)
              .toDouble(),
          15.0,
          reason: 'new assignment uses the latest rate',
        );

        await expectLater(
          () => master.upsertStyleOperation(
            actor: manager,
            styleId: style.id,
            operationId: operation.id,
            rate: -2,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'invalid_rate'),
          ),
        );
        await expectLater(
          () => master.deleteStyleOperation(styleOpId, actor: manager),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'mapping_in_use'),
          ),
        );
      },
    );
  });

  group('permissions and login records', () {
    test(
      'workers only see their own record and cannot change master data',
      () async {
        final own = await master.listWorkers(actor: workerUser);
        expect(own.map((w) => w.id), [worker.id]);
        expect(
          await master.getWorker(otherWorker.id, actor: workerUser),
          isNull,
        );

        await expectLater(
          () => master.setWorkerActive(
            worker.id,
            actor: workerUser,
            isActive: false,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => master.saveOperation(
            actor: workerUser,
            name: 'Worker operation',
            defaultRate: 1,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => master.upsertStyleOperation(
            actor: workerUser,
            styleId: style.id,
            operationId: operation.id,
            rate: 20,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => master.deleteStyleOperation(styleOpId, actor: otherWorkerUser),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
        await expectLater(
          () => auth.createWorkerUser(
            actor: workerUser,
            name: 'Ravi',
            username: 'ravi.login',
            password: 'secret1',
            workerId: worker.id,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'manager_only'),
          ),
        );
      },
    );

    test(
      'detects duplicate login usernames before creating a worker login',
      () async {
        await auth.createWorkerUser(
          actor: manager,
          name: 'Ravi',
          username: 'ravi.login',
          password: 'secret1',
          workerId: worker.id,
        );
        expect(
          await auth.usernameExists(' RAVI.LOGIN ', actor: manager),
          isTrue,
        );
        expect(await auth.usernameExists('new.login', actor: manager), isFalse);
        await expectLater(
          () => auth.createWorkerUser(
            actor: manager,
            name: 'Kumar',
            username: 'ravi.login',
            password: 'secret1',
            workerId: otherWorker.id,
          ),
          throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'dup_username'),
          ),
        );
      },
    );
  });
}
