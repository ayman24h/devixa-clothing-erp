import '../errors/failures.dart';

/// Sealed Result type encapsulating operational Success or Failure outcomes.
sealed class Result<T> {
  const Result();

  /// Pattern matching handler executing [success] or [failure] callbacks based on underlying type.
  R when<R>({
    required R Function(T data) success,
    required R Function(Failure failure) failure,
  }) {
    final self = this;
    if (self is Success<T>) return success(self.data);
    return failure((self as Error<T>).failure);
  }

  bool get isSuccess => this is Success<T>;
  T? get dataOrNull => this is Success<T> ? (this as Success<T>).data : null;
}

/// Represents a successful operation result containing [data].
class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;
}

/// Represents a failed operation result containing a [failure].
class Error<T> extends Result<T> {
  const Error(this.failure);
  final Failure failure;
}

