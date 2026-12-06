/// Domain-level errors. The data layer maps transport errors into these.
sealed class Failure implements Exception {
  const Failure(this.message, [this.details = const []]);
  final String message;
  final List<String> details;

  @override
  String toString() => message;
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No connection. Check your internet and try again.',
  ]);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Your session has expired. Please sign in again.',
    super.details,
  ]);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure([
    super.message = 'You do not have permission to do this.',
    super.details,
  ]);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([
    super.message = 'The record was not found.',
    super.details,
  ]);
}

class ConflictFailure extends Failure {
  const ConflictFailure([
    super.message = 'The action is not allowed in the current state.',
    super.details,
  ]);
}

class ValidationFailure extends Failure {
  const ValidationFailure([
    super.message = 'Some values are not valid.',
    super.details,
  ]);
}

class RateLimitFailure extends Failure {
  const RateLimitFailure(super.message, {this.retryAfterSeconds});
  final int? retryAfterSeconds;
}

class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Something went wrong on the server.',
    super.details,
  ]);
}
