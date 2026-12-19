import 'dart:math';

import 'package:app/core/errors/failures.dart';

/// The app's one automatic retry policy, set on `ProviderScope.retry`
/// (lib/main.dart, and the test helpers that build a ProviderScope).
///
/// Riverpod calls it when a provider's `build` throws: [retryCount] is 0
/// before the first retry; a `null` answer stops and shows the error.
/// Only loads retry: an action (submit, delete, any write) sets its state
/// itself and never reaches this.
///
/// - Only a [Failure] whose [Failure.isTransient] is true is retried
///   (no connection, timeout, 5xx, 429). A 4xx, an [UnknownFailure], a
///   programming error or any other exception shows at once.
/// - At most [maxRetries]: after about 1 s, 2 s and 4 s, each ±20 %.
/// - [RateLimitedFailure]: waits its `retryAfter` when it is at most
///   [maxRateLimitWait]; longer or unknown, no retry.
/// - [offline] (the app knows the server is unreachable: `Reachability`):
///   a [NetworkFailure] is not retried; the screen shows the error, and the
///   load runs again by itself when the connection is back (AppAsyncView).
///   main.dart passes `reachability.isOffline`.
Duration? appRetry(
  int retryCount,
  Object error, {
  Random? random,
  bool offline = false,
}) {
  if (retryCount >= maxRetries) return null;
  if (error is! Failure || !error.isTransient) return null;
  if (offline && error is NetworkFailure) return null;
  if (error is RateLimitedFailure) {
    final wait = error.retryAfter;
    return wait != null && wait <= maxRateLimitWait ? wait : null;
  }
  final base = _baseDelay * (1 << retryCount);
  final jitter = 1 + (((random ?? _random).nextDouble() * 2) - 1) * maxJitter;
  return base * jitter;
}

/// Retries after the first try.
const maxRetries = 3;

/// ± share of each delay, so many phones don't retry in step.
const maxJitter = 0.2;

/// The longest `Retry-After` worth waiting for on a screen.
const maxRateLimitWait = Duration(seconds: 10);

const _baseDelay = Duration(seconds: 1);
final _random = Random();
