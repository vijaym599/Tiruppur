import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PasswordHasher {
  static const _iterations = 120000; // simple stretch factor

  static String generateSalt([int length = 16]) {
    final rand = Random.secure();
    final bytes = List<int>.generate(length, (_) => rand.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String hash(String password, String salt) {
    // PBKDF2-like simple stretch using HMAC-SHA256 (no extra dep).
    final saltBytes = utf8.encode(salt);
    List<int> block = utf8.encode(password) + saltBytes;
    var digest = sha256.convert(block).bytes;
    for (var i = 0; i < _iterations; i++) {
      final hmac = Hmac(sha256, saltBytes);
      digest = hmac.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  static bool verify(String password, String salt, String expectedHash) {
    final actual = hash(password, salt);
    return _constantTimeEquals(actual, expectedHash);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}
