/// استثناءات طبقة البيانات.
class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => 'AppException: $message';
}

class DatabaseException extends AppException {
  DatabaseException(super.message);
}

class AuthException extends AppException {
  AuthException(super.message);
}

class BusinessRuleException extends AppException {
  BusinessRuleException(super.message);
}
