import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/app_exception.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/authz.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/utils/password_hasher.dart';
import '../database/app_database.dart';
import '../models/models.dart';

class AuthRepository {
  AuthRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;
  final _uuid = const Uuid();

  Future<void> ensureSeedAdmin() async {
    final db = await _db.database;
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM users'),
        ) ??
        0;
    if (count > 0) return;
    final salt = PasswordHasher.generateSalt();
    final user = AppUser(
      id: _uuid.v4(),
      name: 'Factory Manager',
      username: 'manager',
      passwordHash: PasswordHasher.hash('manager123', salt),
      salt: salt,
      role: UserRole.manager,
      isActive: true,
      createdAt: AppUtils.nowIso(),
    );
    await db.insert('users', user.toMap());
  }

  Future<AppUser?> login(String username, String password) async {
    final db = await _db.database;
    final rows = await db.query(
      'users',
      where: 'LOWER(username) = ? AND is_active = 1',
      whereArgs: [username.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final user = AppUser.fromMap(rows.first);
    if (!PasswordHasher.verify(password, user.salt, user.passwordHash)) {
      return null;
    }
    return user;
  }

  Future<AppUser?> getById(String id) async {
    final db = await _db.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  /// Minimum length accepted for a new password.
  static const int minPasswordLength = 6;

  /// Returns a user-facing validation message, or null when [password] is OK.
  static String? validateNewPassword(String password) {
    if (password.trim().length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters.';
    }
    return null;
  }

  /// Changes the signed-in user's own password.
  ///
  /// The current password is verified with the existing salted hash before any
  /// write. The session (stored user id) is intentionally left untouched.
  Future<void> changeOwnPassword({
    required AppUser? actor,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (actor == null) throw AppException.notAllowed;
    final validation = validateNewPassword(newPassword);
    if (validation != null) {
      throw AppException(validation, code: 'weak_password');
    }

    final db = await _db.database;
    final rows = await db.query(
      'users',
      where: 'id = ? AND is_active = 1',
      whereArgs: [actor.id],
      limit: 1,
    );
    if (rows.isEmpty) throw AppException.notAllowed;
    final stored = AppUser.fromMap(rows.first);
    if (!PasswordHasher.verify(
      currentPassword,
      stored.salt,
      stored.passwordHash,
    )) {
      throw const AppException(
        'Current password is incorrect.',
        code: 'bad_current_password',
      );
    }
    final salt = PasswordHasher.generateSalt();
    await db.update(
      'users',
      {'password_hash': PasswordHasher.hash(newPassword, salt), 'salt': salt},
      where: 'id = ?',
      whereArgs: [stored.id],
    );
  }

  /// Manager-only: resets a worker login password.
  ///
  /// Only rows with role = 'worker' are eligible, so this can never reset (or
  /// escalate) a manager account. No current password is required; the new
  /// password is stored with a fresh salt.
  Future<void> resetWorkerPassword({
    required AppUser? actor,
    required String workerId,
    required String newPassword,
  }) async {
    Authz.requireManager(actor);
    final validation = validateNewPassword(newPassword);
    if (validation != null) {
      throw AppException(validation, code: 'weak_password');
    }

    final db = await _db.database;
    final rows = await db.query(
      'users',
      where: 'worker_id = ? AND role = ?',
      whereArgs: [workerId, UserRole.worker.value],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException(
        'No active worker login is linked to this worker.',
        code: 'worker_login_missing',
      );
    }
    final salt = PasswordHasher.generateSalt();
    await db.update(
      'users',
      {'password_hash': PasswordHasher.hash(newPassword, salt), 'salt': salt},
      where: 'id = ? AND role = ?',
      whereArgs: [rows.first['id'], UserRole.worker.value],
    );
  }

  /// Manager-only: activates or deactivates a worker login.
  ///
  /// Manager accounts cannot be toggled through this path.
  Future<void> setWorkerLoginActive(
    String workerId, {
    required AppUser? actor,
    required bool isActive,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    await db.update(
      'users',
      {'is_active': isActive ? 1 : 0},
      where: 'worker_id = ? AND role = ?',
      whereArgs: [workerId, UserRole.worker.value],
    );
  }

  /// Manager-only pre-check so a duplicate username never leaves a worker
  /// record without its intended login.
  Future<bool> usernameExists(String username, {AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final rows = await db.query(
      'users',
      columns: ['id'],
      where: 'LOWER(username) = ?',
      whereArgs: [username.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Manager-only admin listing. Never exposes password hashes or salts.
  Future<List<Map<String, Object?>>> listWorkerLogins({
    required AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    return db.query(
      'users',
      columns: ['id', 'name', 'username', 'worker_id', 'is_active', 'role'],
      where: 'role = ?',
      whereArgs: [UserRole.worker.value],
      orderBy: 'name COLLATE NOCASE',
    );
  }

  Future<AppUser> createWorkerUser({
    required String name,
    required String username,
    required String password,
    required String workerId,
    AppUser? actor,
  }) async {
    Authz.requireManager(actor);
    final cleanUsername = username.trim().toLowerCase();
    if (cleanUsername.length < 3) {
      throw const AppException(
        'Username must be at least 3 characters.',
        code: 'invalid_username',
      );
    }
    final validation = validateNewPassword(password);
    if (validation != null) {
      throw AppException(validation, code: 'weak_password');
    }
    final db = await _db.database;
    final salt = PasswordHasher.generateSalt();
    final user = AppUser(
      id: _uuid.v4(),
      name: name.trim(),
      username: cleanUsername,
      passwordHash: PasswordHasher.hash(password, salt),
      salt: salt,
      role: UserRole.worker,
      workerId: workerId,
      isActive: true,
      createdAt: AppUtils.nowIso(),
    );
    try {
      await db.insert('users', user.toMap());
      return user;
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not create worker login.');
    }
  }

  /// Kept for the existing worker form; delegates to the guarded toggle.
  Future<void> deactivateUserByWorkerId(String workerId, {AppUser? actor}) =>
      setWorkerLoginActive(workerId, actor: actor, isActive: false);
}

const _maxMasterNameLength = 80;

String _requiredName(String value, String message) {
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed.length > _maxMasterNameLength) {
    throw AppException(message, code: 'invalid_name');
  }
  return trimmed;
}

double _validRate(double rate) {
  if (!rate.isFinite || rate < 0) {
    throw const AppException(
      'Rate must be a non-negative number.',
      code: 'invalid_rate',
    );
  }
  return rate;
}

String? _optionalPhone(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 7 || digits.length > 15) {
    throw const AppException(
      'Enter a valid phone number.',
      code: 'invalid_phone',
    );
  }
  return trimmed;
}

class MasterRepository {
  MasterRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;
  final _uuid = const Uuid();

  // Workers
  /// Workers may only see their own record; managers see all workers.
  Future<List<Worker>> listWorkers({
    bool includeInactive = true,
    AppUser? actor,
  }) async {
    final db = await _db.database;
    final clauses = <String>[];
    final args = <Object?>[];
    if (!includeInactive) clauses.add('is_active = 1');
    if (actor?.role == UserRole.worker) {
      final workerId = actor?.workerId;
      if (workerId == null) return <Worker>[];
      clauses.add('id = ?');
      args.add(workerId);
    }
    final where = clauses.isEmpty ? null : clauses.join(' AND ');
    final rows = await db.query(
      'workers',
      where: where,
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Worker.fromMap).toList();
  }

  Future<Worker?> getWorker(String id, {AppUser? actor}) async {
    final rows = await listWorkers(actor: actor);
    for (final worker in rows) {
      if (worker.id == id) return worker;
    }
    return null;
  }

  Future<Worker> saveWorker({
    AppUser? actor,
    String? id,
    required String name,
    String? phone,
    String? skill,
    bool isActive = true,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final worker = Worker(
      id: id ?? _uuid.v4(),
      name: _requiredName(name, 'Enter a valid worker name.'),
      phone: _optionalPhone(phone),
      skill: skill?.trim().isEmpty == true ? null : skill?.trim(),
      isActive: isActive,
      createdAt: AppUtils.nowIso(),
    );
    try {
      final duplicate = await db.query(
        'workers',
        columns: ['id'],
        where: 'LOWER(name) = ? AND id <> ?',
        whereArgs: [worker.name.toLowerCase(), worker.id],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw const AppException(
          'A worker with this name already exists.',
          code: 'duplicate_worker',
        );
      }
      if (id == null) {
        await db.insert('workers', worker.toMap());
      } else {
        final existing = await db.query(
          'workers',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (existing.isEmpty) {
          throw const AppException('Worker not found.', code: 'not_found');
        }
        final createdAt = existing.first['created_at'] as String;
        await db.update(
          'workers',
          {...worker.toMap(), 'created_at': createdAt},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      return (await db.query(
        'workers',
        where: 'id = ?',
        whereArgs: [worker.id],
        limit: 1,
      )).map(Worker.fromMap).first;
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not save worker.');
    }
  }

  /// Deactivation only flips the flag; production, earnings and payments remain.
  Future<Worker> setWorkerActive(
    String id, {
    required AppUser? actor,
    required bool isActive,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final existing = await db.query(
      'workers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (existing.isEmpty) {
      throw const AppException('Worker not found.', code: 'not_found');
    }
    await db.update(
      'workers',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    return Worker.fromMap(
      (await db.query(
        'workers',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      )).first,
    );
  }

  // Styles
  Future<List<GarmentStyle>> listStyles({bool includeInactive = true}) async {
    final db = await _db.database;
    final rows = await db.query(
      'styles',
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'created_at DESC',
    );
    return rows.map(GarmentStyle.fromMap).toList();
  }

  Future<GarmentStyle> saveStyle({
    AppUser? actor,
    String? id,
    required String code,
    required String name,
    String? description,
    bool isActive = true,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final row = GarmentStyle(
      id: id ?? _uuid.v4(),
      code: code.trim().toUpperCase(),
      name: name.trim(),
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
      isActive: isActive,
      createdAt: AppUtils.nowIso(),
    );
    try {
      if (id == null) {
        await db.insert('styles', row.toMap());
      } else {
        final existing = await db.query(
          'styles',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        final createdAt = existing.isNotEmpty
            ? existing.first['created_at'] as String
            : row.createdAt;
        await db.update(
          'styles',
          {...row.toMap(), 'created_at': createdAt},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      return (await db.query(
        'styles',
        where: 'id = ?',
        whereArgs: [row.id],
        limit: 1,
      )).map(GarmentStyle.fromMap).first;
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not save style.');
    }
  }

  // Operations
  Future<List<Operation>> listOperations({bool includeInactive = true}) async {
    final db = await _db.database;
    final rows = await db.query(
      'operations',
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Operation.fromMap).toList();
  }

  Future<Operation> saveOperation({
    AppUser? actor,
    String? id,
    required String name,
    required double defaultRate,
    bool isActive = true,
  }) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final row = Operation(
      id: id ?? _uuid.v4(),
      name: _requiredName(name, 'Enter a valid operation name.'),
      defaultRate: _validRate(defaultRate),
      isActive: isActive,
      createdAt: AppUtils.nowIso(),
    );
    try {
      final duplicate = await db.query(
        'operations',
        columns: ['id'],
        where: 'LOWER(name) = ? AND id <> ?',
        whereArgs: [row.name.toLowerCase(), row.id],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw const AppException(
          'An operation with this name already exists.',
          code: 'duplicate_operation',
        );
      }
      if (id == null) {
        await db.insert('operations', row.toMap());
      } else {
        final existing = await db.query(
          'operations',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (existing.isEmpty) {
          throw const AppException('Operation not found.', code: 'not_found');
        }
        // Historical rows store operation names as joined labels, so keep the
        // name stable once the operation has been used in production.
        if (existing.first['name'] != row.name) {
          final refs = await db.rawQuery(
            '''
            SELECT
              (SELECT COUNT(*) FROM order_assignments WHERE operation_id = ?) +
              (SELECT COUNT(*) FROM production_submissions WHERE operation_id = ?) AS refs
            ''',
            [id, id],
          );
          if (((refs.first['refs'] as num?) ?? 0) > 0) {
            throw const AppException(
              'Cannot rename an operation used by existing production records.',
              code: 'operation_in_use',
            );
          }
        }
        final createdAt = existing.first['created_at'] as String;
        await db.update(
          'operations',
          {...row.toMap(), 'created_at': createdAt},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      return (await db.query(
        'operations',
        where: 'id = ?',
        whereArgs: [row.id],
        limit: 1,
      )).map(Operation.fromMap).first;
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not save operation.');
    }
  }

  /// Guarded delete: referenced operations are never removed.
  Future<void> deleteOperation(String id, {AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final refs = await db.rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM style_operations WHERE operation_id = ?) +
        (SELECT COUNT(*) FROM order_assignments WHERE operation_id = ?) +
        (SELECT COUNT(*) FROM production_submissions WHERE operation_id = ?) AS refs
      ''',
      [id, id, id],
    );
    if (((refs.first['refs'] as num?) ?? 0) > 0) {
      throw const AppException(
        'This operation is used by existing records and cannot be deleted.',
        code: 'operation_in_use',
      );
    }
    await db.delete('operations', where: 'id = ?', whereArgs: [id]);
  }

  // Style operations (rate per style-operation)
  Future<List<Map<String, Object?>>> listStyleOperations(String styleId) async {
    final db = await _db.database;
    return db.rawQuery(
      '''
      SELECT so.id, so.style_id, so.operation_id, so.rate, o.name as operation_name, o.is_active as operation_active
      FROM style_operations so
      JOIN operations o ON o.id = so.operation_id
      WHERE so.style_id = ?
      ORDER BY o.name COLLATE NOCASE
    ''',
      [styleId],
    );
  }

  Future<void> upsertStyleOperation({
    AppUser? actor,
    required String styleId,
    required String operationId,
    required double rate,
    String? id,
  }) async {
    Authz.requireManager(actor);
    final cleanRate = _validRate(rate);
    final db = await _db.database;
    final style = await db.query(
      'styles',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [styleId],
      limit: 1,
    );
    if (style.isEmpty) {
      throw const AppException('Style not found.', code: 'not_found');
    }
    final operation = await db.query(
      'operations',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [operationId],
      limit: 1,
    );
    if (operation.isEmpty) {
      throw const AppException('Operation not found.', code: 'not_found');
    }
    final existing = await db.query(
      'style_operations',
      where: 'style_id = ? AND operation_id = ?',
      whereArgs: [styleId, operationId],
      limit: 1,
    );
    try {
      if (existing.isEmpty) {
        await db.insert('style_operations', {
          'id': id ?? _uuid.v4(),
          'style_id': styleId,
          'operation_id': operationId,
          'rate': cleanRate,
        });
      } else {
        // Only the master rate changes here; assignment snapshots are immutable.
        await db.update(
          'style_operations',
          {'rate': cleanRate},
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      }
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not save style operation rate.');
    }
  }

  Future<void> deleteStyleOperation(String id, {AppUser? actor}) async {
    Authz.requireManager(actor);
    final db = await _db.database;
    final refs =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM order_assignments WHERE style_operation_id = ?',
            [id],
          ),
        ) ??
        0;
    if (refs > 0) {
      throw const AppException(
        'This rate is linked to existing assignments and cannot be removed.',
        code: 'mapping_in_use',
      );
    }
    try {
      await db.delete('style_operations', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not remove style operation.');
    }
  }
}
