/// Domain-level errors. The data layer maps transport errors into these.
sealed class Failure implements Exception {
  const Failure(this.message, [this.details = const [], this.code]);
  final String message;
  final List<String> details;

  /// The server's machine-readable `code` (for example
  /// `SYSTEM_RESTORE_IN_PROGRESS`), when it sent one. Show [message]; switch
  /// on [code].
  final String? code;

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
    super.code,
  ]);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure([
    super.message = 'You do not have permission to do this.',
    super.details,
    super.code,
  ]);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([
    super.message = 'The record was not found.',
    super.details,
    super.code,
  ]);
}

class ConflictFailure extends Failure {
  const ConflictFailure([
    super.message = 'The action is not allowed in the current state.',
    super.details,
    super.code,
  ]);
}

class ValidationFailure extends Failure {
  const ValidationFailure([
    super.message = 'Some values are not valid.',
    super.details,
    super.code,
  ]);
}

class PayloadTooLargeFailure extends Failure {
  const PayloadTooLargeFailure([
    super.message = 'The file is too large.',
    super.details,
    super.code,
  ]);
}

/// A dependency the server needs is missing or down (502 / 503).
class ServiceUnavailableFailure extends Failure {
  const ServiceUnavailableFailure([
    super.message = 'The service is not available right now.',
    super.details,
    super.code,
  ]);
}

/// A file problem on the device: refused before upload (wrong type or too
/// large), or a download that could not be saved.
class FileRejectedFailure extends Failure {
  const FileRejectedFailure(super.message);
}

class RateLimitFailure extends Failure {
  const RateLimitFailure(String message, {this.retryAfterSeconds, String? code})
    : super(message, const [], code);
  final int? retryAfterSeconds;
}

class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Something went wrong on the server.',
    super.details,
    super.code,
  ]);
}
