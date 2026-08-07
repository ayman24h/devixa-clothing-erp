/// Custom application exception types thrown by data sources and repositories.
class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => 'AppException: $message';
}

/// Thrown when database operations fail.
class DatabaseException extends AppException {
  DatabaseException(super.message);
}

/// Thrown when authentication or authorization fails.
class AuthException extends AppException {
  AuthException(super.message);
}

/// Thrown when business rules or constraints are violated.
class BusinessRuleException extends AppException {
  BusinessRuleException(super.message);
}

