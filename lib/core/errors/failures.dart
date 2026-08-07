import 'package:equatable/equatable.dart';

/// Abstract representation of domain-level errors and failures.
abstract class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Indicates a database or persistence layer failure.
class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

/// Indicates a data validation or constraint violation failure.
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Indicates an authentication or authorization failure.
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

/// Indicates a requested entity was not found.
class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// Indicates a business logic constraint failure.
class BusinessRuleFailure extends Failure {
  const BusinessRuleFailure(super.message);
}

/// Indicates an unhandled or unexpected error.
class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}

