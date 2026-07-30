import 'dart:convert';

import 'package:crypto/crypto.dart';

/// تجزئة كلمات المرور باستخدام SHA-256 مع ملح.
class PasswordHasher {
  PasswordHasher._();

  static String hash(String password, {String salt = 'am_tech_erp_salt'}) {
    final bytes = utf8.encode('$salt$password');
    return sha256.convert(bytes).toString();
  }

  static bool verify(String password, String hashed, {String salt = 'am_tech_erp_salt'}) {
    return hash(password, salt: salt) == hashed;
  }
}
