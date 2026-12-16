import 'package:flutter_test/flutter_test.dart';
import 'package:tiruppur_line_manager/core/utils/app_utils.dart';
import 'package:tiruppur_line_manager/core/utils/password_hasher.dart';

void main() {
  test('password hash verifies', () {
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hash('secret123', salt);
    expect(PasswordHasher.verify('secret123', salt, hash), isTrue);
    expect(PasswordHasher.verify('wrong', salt, hash), isFalse);
  });

  test('week key is stable', () {
    final d = DateTime(2026, 12, 14);
    expect(AppUtils.weekKey(d).startsWith('2026-W'), isTrue);
  });
}
