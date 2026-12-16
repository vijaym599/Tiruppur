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
    final validation = validateNewPassword(password);
    if (validation != null) {
      throw AppException(validation, code: 'weak_password');
    }
    final db = await _db.database;
    final salt = PasswordHasher.generateSalt();
    final user = AppUser(
      id: _uuid.v4(),
      name: name.trim(),
      username: username.trim().toLowerCase(),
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

class MasterRepository {
  MasterRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;
  final AppDatabase _db;
  final _uuid = const Uuid();

  // Workers
  Future<List<Worker>> listWorkers({bool includeInactive = true}) async {
    final db = await _db.database;
    final rows = await db.query(
      'workers',
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Worker.fromMap).toList();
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
      name: name.trim(),
      phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
      skill: skill?.trim().isEmpty == true ? null : skill?.trim(),
      isActive: isActive,
      createdAt: AppUtils.nowIso(),
    );
    try {
      if (id == null) {
        await db.insert('workers', worker.toMap());
      } else {
        final existing = await db.query(
          'workers',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        final createdAt = existing.isNotEmpty
            ? existing.first['created_at'] as String
            : worker.createdAt;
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
      name: name.trim(),
      defaultRate: defaultRate,
      isActive: isActive,
      createdAt: AppUtils.nowIso(),
    );
    try {
      if (id == null) {
        await db.insert('operations', row.toMap());
      } else {
        final existing = await db.query(
          'operations',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        final createdAt = existing.isNotEmpty
            ? existing.first['created_at'] as String
            : row.createdAt;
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
    final db = await _db.database;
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
          'rate': rate,
        });
      } else {
        await db.update(
          'style_operations',
          {'rate': rate},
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
    try {
      await db.delete('style_operations', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw friendlyError(e, fallback: 'Could not remove style operation.');
    }
  }
}
