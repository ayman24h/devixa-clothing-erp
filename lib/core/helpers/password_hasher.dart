import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Password hashing helper using SHA-256 with salted digest.
class PasswordHasher {
  PasswordHasher._();

  /// Hashes a raw password string with an optional salt using SHA-256 algorithm.
  static String hash(String password, {String salt = 'am_tech_erp_salt'}) {
    final bytes = utf8.encode('$salt$password');
    return sha256.convert(bytes).toString();
  }

  /// Verifies a raw password input against an existing stored hash digest.
  static bool verify(String password, String hashed, {String salt = 'am_tech_erp_salt'}) {
    return hash(password, salt: salt) == hashed;
  }
}

