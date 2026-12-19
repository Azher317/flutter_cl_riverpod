// Rule: a failed load is retried only when retrying can help (Failure.
// isTransient), at most 3 times, after about 1 s, 2 s and 4 s (±20 %); a
// rate limit waits its Retry-After only when it is 10 s or less; while the
// app knows it is offline, a NetworkFailure is not retried at all
// (lib/core/errors/retry_policy.dart).
import 'dart:math';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/errors/retry_policy.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Random that always returns [value] from nextDouble.
class _Fixed implements Random {
  _Fixed(this.value);
  final double value;
  @override
  double nextDouble() => value;
  @override
  int nextInt(int max) => 0;
  @override
  bool nextBool() => false;
}

void main() {
  const transient = <Failure>[
    NetworkFailure(''),
    TimeoutFailure(),
    ServerFailure(''),
  ];
  const never = <Failure>[
    BadRequestFailure(''),
    UnauthorizedFailure(''),
    ForbiddenFailure(''),
    NotFoundFailure(''),
    ConflictFailure(''),
    ValidationFailure(''),
    UpdateRequiredFailure(),
    MaintenanceFailure(retryAfter: Duration(seconds: 5)),
    CancelledFailure(),
    UnknownFailure(),
    InvalidCredentialsFailure(''),
    CacheFailure(''),
  ];
  const seconds = [1, 2, 4];

  for (final failure in transient) {
    group('${failure.runtimeType}', () {
      for (var count = 0; count < 3; count++) {
        test('retry $count: after ${seconds[count]} s ±20 %', () {
          final base = Duration(seconds: seconds[count]);
          final delay = appRetry(count, failure)!;
          expect(delay, greaterThanOrEqualTo(base * 0.8));
          expect(delay, lessThanOrEqualTo(base * 1.2));
          // The jitter's two ends.
          expect(appRetry(count, failure, random: _Fixed(0)), base * 0.8);
          expect(appRetry(count, failure, random: _Fixed(1)), base * 1.2);
        });
      }
      test('retry 3: none (at most 3 retries)', () {
        expect(appRetry(3, failure), isNull);
      });
    });
  }

  for (final failure in never) {
    test('${failure.runtimeType}: never retried', () {
      for (var count = 0; count <= 3; count++) {
        expect(appRetry(count, failure), isNull, reason: 'retry $count');
      }
    });
  }

  group('offline', () {
    test('NetworkFailure: never retried while offline', () {
      for (var count = 0; count <= 3; count++) {
        expect(
          appRetry(count, const NetworkFailure(''), offline: true),
          isNull,
          reason: 'retry $count',
        );
      }
    });
    test('the other transient kinds keep their delays while offline', () {
      for (final failure in const <Failure>[
        TimeoutFailure(),
        ServerFailure(''),
      ]) {
        expect(
          appRetry(0, failure, offline: true, random: _Fixed(0)),
          const Duration(seconds: 1) * 0.8,
          reason: '${failure.runtimeType}',
        );
      }
    });
  });

  group('RateLimitedFailure', () {
    test('Retry-After 5 s: waits exactly 5 s, at most 3 times', () {
      const f = RateLimitedFailure(retryAfter: Duration(seconds: 5));
      for (var count = 0; count < 3; count++) {
        expect(appRetry(count, f), const Duration(seconds: 5));
      }
      expect(appRetry(3, f), isNull);
    });
    test('Retry-After 10 s: still waits', () {
      const f = RateLimitedFailure(retryAfter: Duration(seconds: 10));
      expect(appRetry(0, f), const Duration(seconds: 10));
    });
    test('Retry-After 30 s: no retry', () {
      const f = RateLimitedFailure(retryAfter: Duration(seconds: 30));
      expect(appRetry(0, f), isNull);
    });
    test('no Retry-After: no retry', () {
      expect(appRetry(0, const RateLimitedFailure()), isNull);
    });
  });

  test('anything that is not a Failure: never retried', () {
    expect(appRetry(0, Exception('boom')), isNull);
    expect(appRetry(0, StateError('bug')), isNull);
    expect(appRetry(0, const FormatException('json')), isNull);
  });
}
