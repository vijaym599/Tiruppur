import 'package:flutter/material.dart';

import '../data/models/models.dart';
import '../data/repositories/repositories.dart';
import '../data/repositories/session_store.dart';
import 'utils/app_exception.dart';

class AppState extends ChangeNotifier {
  final AuthRepository auth;
  final SessionStore sessionStore;

  AppState({required this.auth, required this.sessionStore});

  AppUser? _currentUser;
  bool _initialized = false;
  bool _busy = false;
  ThemeMode _themeMode = ThemeMode.system;
  Locale _locale = const Locale('en');

  AppUser? get currentUser => _currentUser;
  bool get initialized => _initialized;
  bool get busy => _busy;
  bool get isLoggedIn => _currentUser != null;
  bool get isManager => _currentUser?.role == UserRole.manager;
  bool get isWorker => _currentUser?.role == UserRole.worker;
  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;

  Future<void> initialize() async {
    await auth.ensureSeedAdmin();
    final userId = await sessionStore.getUserId();
    if (userId != null) {
      final user = await auth.getById(userId);
      if (user != null && user.isActive) {
        _currentUser = user;
      } else {
        await sessionStore.clear();
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<String?> login(String username, String password) async {
    _setBusy(true);
    try {
      final user = await auth.login(username, password);
      if (user == null) return 'Invalid username or password.';
      _currentUser = user;
      await sessionStore.saveUserId(user.id);
      notifyListeners();
      return null;
    } finally {
      _setBusy(false);
    }
  }

  /// Changes the current user's password without clearing the saved session.
  /// Returns a user-facing error message, or null on success.
  Future<String?> changeOwnPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) return 'You must be signed in to change a password.';
    _setBusy(true);
    try {
      await auth.changeOwnPassword(
        actor: user,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      // Refresh so the in-memory user carries the new salt/hash.
      _currentUser = await auth.getById(user.id) ?? user;
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    _currentUser = null;
    await sessionStore.clear();
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void setLocale(Locale locale) {
    _locale = locale;
    notifyListeners();
  }

  void _setBusy(bool v) {
    _busy = v;
    notifyListeners();
  }
}
