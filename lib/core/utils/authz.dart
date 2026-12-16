import '../../data/models/models.dart';
import 'app_exception.dart';

class Authz {
  static void requireManager(AppUser? actor) {
    if (actor == null || actor.role != UserRole.manager) {
      throw AppException.managerOnly;
    }
  }

  static void requireWorkerOwner(AppUser? actor, String workerId) {
    if (actor == null) throw AppException.notAllowed;
    if (actor.role == UserRole.manager) return;
    if (actor.role == UserRole.worker && actor.workerId == workerId) return;
    throw const AppException(
      'You can only access your own worker data.',
      code: 'ownership',
    );
  }

  static void requireSelfOrManager(AppUser? actor, String userId) {
    if (actor == null) throw AppException.notAllowed;
    if (actor.role == UserRole.manager || actor.id == userId) return;
    throw const AppException(
      'You can only change your own password.',
      code: 'self_or_manager',
    );
  }

  static void requireWorker(AppUser? actor) {
    if (actor == null ||
        actor.role != UserRole.worker ||
        actor.workerId == null) {
      throw const AppException(
        'Only an active worker account can perform this action.',
        code: 'worker_only',
      );
    }
  }
}
