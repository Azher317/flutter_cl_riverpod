// Domain failures — *returned* (inside a `Left`), never thrown. This is the
// only error vocabulary the domain/presentation layers see. Each mirrors an
// exception from `exceptions.dart` 1:1 (plus [UnknownFailure] for anything
// else); `SafeRepositoryCall.guard` does the translation. `Failure` is
// `sealed` so the UI can exhaustively `switch` on it (see
// `FailureX.localizeFailure`, the only such switch).

/// A failed call, as the domain and the UI see it.
///
/// [message] is the backend's own short text (already filtered by
/// `ApiEnvelope.errorMessage`) or empty. Only the "content" kinds show it:
/// [BadRequestFailure], [ForbiddenFailure], [NotFoundFailure],
/// [ConflictFailure] and [ValidationFailure]. Every other kind shows the
/// app's own text.
///
/// [isTransient]: trying the same call again later may well succeed. True
/// for [NetworkFailure], [TimeoutFailure], [ServerFailure] (5xx) and
/// [RateLimitedFailure]; false for every other kind, including
/// [MaintenanceFailure] (the server says when), [UnknownFailure] (a bug, not
/// a blip) and every other 4xx. The automatic retry policy reads it.
///
/// [isSilent]: nothing is shown for it ([CancelledFailure] only).
/// `localizeFailure` returns '' and `showFailure` does nothing.
sealed class Failure {
  const Failure(this.message);
  final String message;

  /// See the class comment.
  bool get isTransient => false;

  /// See the class comment.
  bool get isSilent => false;
}

/// No connection: offline, DNS, socket error. [serverDown]: the phone's
/// internet works and only our server can't be reached, so the user reads
/// "can't reach the server" instead of "no internet".
class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {this.serverDown = false});

  final bool serverDown;

  @override
  bool get isTransient => true;
}

/// The server took too long to connect, accept or answer.
class TimeoutFailure extends Failure {
  const TimeoutFailure() : super('');

  @override
  bool get isTransient => true;
}

class BadRequestFailure extends Failure {
  const BadRequestFailure(super.message);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

class ConflictFailure extends Failure {
  const ConflictFailure(super.message);
}

/// 422 (or a 400 naming fields). [fieldErrors]: field name → short message,
/// for showing under each field; may be empty.
class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {this.fieldErrors = const {}});
  final Map<String, String> fieldErrors;
}

/// 426: the app must be updated before it can talk to the server.
class UpdateRequiredFailure extends Failure {
  const UpdateRequiredFailure() : super('');
}

/// 429. [retryAfter]: how long the server asked to wait, at most an hour;
/// `null` when it didn't say.
class RateLimitedFailure extends Failure {
  const RateLimitedFailure({this.retryAfter}) : super('');
  final Duration? retryAfter;

  @override
  bool get isTransient => true;
}

/// 503: under maintenance. [retryAfter] as for [RateLimitedFailure].
class MaintenanceFailure extends Failure {
  const MaintenanceFailure({this.retryAfter}) : super('');
  final Duration? retryAfter;
}

/// 5xx (other than 503). Its message is never shown.
class ServerFailure extends Failure {
  const ServerFailure(super.message);

  @override
  bool get isTransient => true;
}

/// The request was cancelled on purpose. Never shown.
class CancelledFailure extends Failure {
  const CancelledFailure() : super('');

  @override
  bool get isSilent => true;
}

/// Something no data source classified (a parse error, a bug). Logged with
/// its stack by `guard()`; the user sees the generic message only.
class UnknownFailure extends Failure {
  const UnknownFailure() : super('');
}

class InvalidCredentialsFailure extends Failure {
  const InvalidCredentialsFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}
