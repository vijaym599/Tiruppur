import 'package:sqflite/sqflite.dart' as sqflite;

import 'app_exception.dart';

/// Maps low-level DB/validation errors to user-friendly messages.
/// Keeps the original error as [cause] for debugging/tests.
AppException friendlyError(Object error, {String? fallback}) {
  if (error is AppException) return error;

  if (error is sqflite.DatabaseException) {
    final msg = error.toString().toLowerCase();
    if (error.isUniqueConstraintError() ||
        msg.contains('unique constraint failed')) {
      if (msg.contains('orders.order_no') || msg.contains('order_no')) {
        return const AppException(
          'Order number already exists. Please use a different order number.',
          code: 'dup_order_no',
        );
      }
      if (msg.contains('users.username') || msg.contains('username')) {
        return const AppException(
          'Username already exists. Please choose a different username.',
          code: 'dup_username',
        );
      }
      if (msg.contains('idx_submission_unique_active') ||
          msg.contains('production_submissions')) {
        return const AppException(
          'A submission already exists for this assignment on the selected date.',
          code: 'dup_submission',
        );
      }
      if (msg.contains('payment_items.submission_id') ||
          msg.contains('payment_items')) {
        return const AppException(
          'This approved submission is already included in a payment record.',
          code: 'dup_payment_item',
        );
      }
      return const AppException(
        'This record already exists. Please check the details and try again.',
        code: 'unique',
      );
    }
    if (msg.contains('foreign key constraint failed')) {
      return const AppException(
        'This action cannot be completed because related data is missing or in use.',
        code: 'fk',
      );
    }
    return AppException(
      fallback ?? 'A database error occurred. Please try again.',
      code: 'db',
    );
  }

  // Preserve known validation messages that were already explicit.
  final text = error.toString().replaceFirst('Exception: ', '').trim();
  if (text.isNotEmpty) return AppException(text, code: 'validation');
  return AppException(fallback ?? 'Something went wrong. Please try again.');
}
