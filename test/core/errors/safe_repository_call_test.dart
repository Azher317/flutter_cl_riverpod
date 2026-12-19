// Rule: every repository turns a data source's exception into a Failure
// through guard() (lib/core/errors/safe_repository_call.dart), so this table
// is tested once here, not again in each feature's repository test.
// The pairs come from the layer rules (CLAUDE.md 6-9): each app exception in
// exceptions.dart has its own Failure, its message carried over; anything
// else is a ServerFailure.
import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/errors/failures.dart';
import 'package:app/core/errors/safe_repository_call.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo with SafeRepositoryCall {}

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

  test('any other error (a parse error) becomes a ServerFailure', () async {
    expect(
      await failureOf(const FormatException('bad json')),
      isA<ServerFailure>(),
    );
  });
}
