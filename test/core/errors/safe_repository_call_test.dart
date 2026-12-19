// Rule: every repository turns a data source's exception into a Failure
// through guard() (lib/core/errors/safe_repository_call.dart), so this table
// is tested once here, not again in each feature's repository test.
// The pairs come from the layer rules (CLAUDE.md 6-9): each app exception in
// exceptions.dart has its own Failure, its message (or data) carried over;
// anything else is an UnknownFailure with no text, logged instead.
import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/errors/failures.dart';
import 'package:app/core/errors/safe_repository_call.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/observability/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo with SafeRepositoryCall {}

Object _asJson(Object body) => body as Map<String, dynamic>;

void main() {
  final repo = _Repo();

  Future<Failure?> failureOf(Object error) async {
    final result = await repo.guard<int>(() async => throw error);
    return result.fold((f) => f, (_) => null);
  }

  test('a call that returns gives its value', () async {
    final result = await repo.guard(() async => 42);
    expect(result.fold((_) => null, (v) => v), 42);
  });

  final cases = <String, (Object, TypeMatcher<Failure>)>{
    'NetworkException': (const NetworkException('m'), isA<NetworkFailure>()),
    'BadRequestException': (
      const BadRequestException('m'),
      isA<BadRequestFailure>(),
    ),
    'UnauthorizedException': (
      const UnauthorizedException('m'),
      isA<UnauthorizedFailure>(),
    ),
    'ForbiddenException': (
      const ForbiddenException('m'),
      isA<ForbiddenFailure>(),
    ),
    'NotFoundException': (const NotFoundException('m'), isA<NotFoundFailure>()),
    'ConflictException': (const ConflictException('m'), isA<ConflictFailure>()),
    'ServerException': (const ServerException('m'), isA<ServerFailure>()),
    'InvalidCredentialsException': (
      const InvalidCredentialsException('m'),
      isA<InvalidCredentialsFailure>(),
    ),
    'CacheException': (const CacheException('m'), isA<CacheFailure>()),
  };

  for (final MapEntry(key: name, value: (error, matcher)) in cases.entries) {
    test(
      '$name becomes its own Failure with the message carried over',
      () async {
        final failure = await failureOf(error);
        expect(failure, matcher);
        expect(failure!.message, 'm');
      },
    );
  }

  final noText = <String, (Object, TypeMatcher<Failure>)>{
    'RequestTimeoutException': (
      const RequestTimeoutException(),
      isA<TimeoutFailure>(),
    ),
    'CancelledException': (const CancelledException(), isA<CancelledFailure>()),
    'UpdateRequiredException': (
      const UpdateRequiredException(),
      isA<UpdateRequiredFailure>(),
    ),
  };
  for (final MapEntry(key: name, value: (error, matcher)) in noText.entries) {
    test('$name becomes its own Failure', () async {
      expect(await failureOf(error), matcher);
    });
  }

  test('ValidationException keeps its message and field errors', () async {
    final failure = await failureOf(
      const ValidationException('m', fieldErrors: {'phone': 'Taken'}),
    );
    expect(failure, isA<ValidationFailure>());
    expect(failure!.message, 'm');
    expect((failure as ValidationFailure).fieldErrors, {'phone': 'Taken'});
  });

  test('RateLimited and Maintenance keep retryAfter', () async {
    const wait = Duration(seconds: 30);
    final limited = await failureOf(
      const RateLimitedException(retryAfter: wait),
    );
    expect((limited! as RateLimitedFailure).retryAfter, wait);
    final down = await failureOf(const MaintenanceException(retryAfter: wait));
    expect((down! as MaintenanceFailure).retryAfter, wait);
  });

  group('any other error', () {
    late _Reporter reporter;
    setUp(() {
      reporter = _Reporter();
      AppLogger.useReporter(reporter);
    });
    tearDown(() => AppLogger.useReporter(const NoopErrorReporter()));

    final others = <String, Object Function()>{
      'a FormatException': () => const FormatException('bad json at <1:2>'),
      'a TypeError': () {
        try {
          // A Model.fromJson reading the wrong type.
          return _asJson('not a map');
        } on Object catch (e) {
          return e;
        }
      },
    };
    for (final MapEntry(key: name, value: make) in others.entries) {
      test(
        '$name becomes an UnknownFailure with no text, and is logged',
        () async {
          final error = make();
          expect(error, anyOf(isA<FormatException>(), isA<TypeError>()));
          final failure = await failureOf(error);
          expect(failure, isA<UnknownFailure>());
          expect(failure!.message, isEmpty);
          expect(reporter.errors, [error]);
        },
      );
    }
  });
}

class _Reporter implements ErrorReporter {
  final errors = <Object>[];

  @override
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) => errors.add(error);

  @override
  void log(String message) {}
}
