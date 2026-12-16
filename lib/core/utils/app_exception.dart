class AppException implements Exception {
  final String message;
  final String? code;
  const AppException(this.message, {this.code});

  @override
  String toString() => message;

  static const managerOnly = AppException(
    'Only a manager can perform this action.',
    code: 'manager_only',
  );
  static const notAllowed = AppException(
    'You do not have permission to perform this action.',
    code: 'not_allowed',
  );
}
