// App exceptions — thrown *inside the data layer only* and translated into a
// [Failure] by the repository (see `SafeRepositoryCall`). They are the app's
// own vocabulary: no `DioException` ever escapes the data layer. The generic
// transport -> exception mapping lives in one place, `NetworkErrorMapper`.

// --- Transport ---------------------------------------------------------------

/// Couldn't reach the server at all (offline, DNS, socket error).
/// [serverDown]: the internet works, only our server doesn't answer
/// (`Reachability.serverDown`).
class NetworkException implements Exception {
  const NetworkException(this.message, {this.serverDown = false});
  final String message;
  final bool serverDown;
}

/// Reached the server, but connecting, sending or receiving took too long.
/// Named apart from `dart:async`'s `TimeoutException`.
class RequestTimeoutException implements Exception {
  const RequestTimeoutException();
}

/// The request was cancelled on purpose (a superseded page, a closed screen).
/// Never shown to a user.
class CancelledException implements Exception {
  const CancelledException();
}

// --- HTTP status ------------------------------------------------------------
// One type per status the UI may reasonably branch on. `NetworkErrorMapper`
// produces these from a `DioException`'s response status code.

/// 400 — the request was rejected as malformed/invalid.
class BadRequestException implements Exception {
  const BadRequestException(this.message);
  final String message;
}

/// 401 — not authenticated / session expired. NOTE: on the login endpoint a
/// 401 means "wrong credentials" instead; that reinterpretation lives in the
/// auth data source, which catches this and throws [InvalidCredentialsException].
class UnauthorizedException implements Exception {
  const UnauthorizedException(this.message);
  final String message;
}

/// 403 — authenticated but not allowed.
class ForbiddenException implements Exception {
  const ForbiddenException(this.message);
  final String message;
}

/// 404 — resource not found.
class NotFoundException implements Exception {
  const NotFoundException(this.message);
  final String message;
}

/// 409 — conflict with current server state (duplicate, version clash, …).
class ConflictException implements Exception {
  const ConflictException(this.message);
  final String message;
}

/// 422, or a 400 whose body names the fields at fault. [fieldErrors] maps a
/// field name to a short message (`ApiEnvelope.fieldErrors`); may be empty.
class ValidationException implements Exception {
  const ValidationException(this.message, {this.fieldErrors = const {}});
  final String message;
  final Map<String, String> fieldErrors;
}

/// 426 — this app version is too old for the server.
class UpdateRequiredException implements Exception {
  const UpdateRequiredException();
}

/// 429 — too many requests. [retryAfter] comes from the `Retry-After` header
/// (`NetworkErrorMapper.parseRetryAfter`); `null` when unknown.
class RateLimitedException implements Exception {
  const RateLimitedException({this.retryAfter});
  final Duration? retryAfter;
}

/// 503 — the server is under maintenance. [retryAfter] as for 429.
class MaintenanceException implements Exception {
  const MaintenanceException({this.retryAfter});
  final Duration? retryAfter;
}

/// Any other 5xx, or a transport failure that is none of the above. Its
/// message is never shown (a 5xx body can hold a stack trace or a token).
class ServerException implements Exception {
  const ServerException(this.message);
  final String message;
}

// --- Feature-specific -------------------------------------------------------

/// Login-only: a 401 on the sign-in endpoint means wrong phone/password, not an
/// expired session. The auth data source maps [UnauthorizedException] → this.
class InvalidCredentialsException implements Exception {
  const InvalidCredentialsException(this.message);
  final String message;
}

// --- Local storage ----------------------------------------------------------

/// A secure-storage read/write/delete failed.
class CacheException implements Exception {
  const CacheException(this.message);
  final String message;
}
