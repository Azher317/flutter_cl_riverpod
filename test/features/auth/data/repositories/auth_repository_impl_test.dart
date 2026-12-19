import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/errors/failures.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:app/features/auth/data/models/user_model.dart';
import 'package:app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:app/features/auth/domain/params/login_params.dart';
import 'package:flutter_test/flutter_test.dart';

/// A data source that returns [user] or throws [error].
class _FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  _FakeAuthRemoteDataSource({this.user, this.error});

  final UserModel? user;
  final Object? error;
  LoginParams? lastParams;

  @override
  Future<UserModel> login(
    LoginParams params, {
    Cancellation? cancelToken,
  }) async {
    lastParams = params;
    if (error != null) throw error!;
    return user!;
  }
}

void main() {
  const params = LoginParams(phone: '07701234567', password: 'secret1');

  test('success: returns the session built from the user model', () async {
    final source = _FakeAuthRemoteDataSource(
      user: const UserModel(
        token: 'tok',
        phoneNumber: '07701234567',
        id: '7',
        fullName: 'Test User',
        role: 1,
        createdAt: '2026-01-01',
      ),
    );
    final repo = AuthRepositoryImpl(remoteDataSource: source);

    final result = await repo.login(params);

    expect(source.lastParams, same(params));
    expect(result.isRight, isTrue);
    final session = result.fold((_) => null, (s) => s)!;
    expect(
      session,
      const AuthSessionEntity(
        token: 'tok',
        user: UserEntity(
          id: '7',
          role: 1,
          name: 'Test User',
          phone: '07701234567',
          createdAt: '2026-01-01',
        ),
      ),
    );
  });

  // One failure is enough here: it proves login goes through guard(). The
  // full exception -> Failure table is tested once in
  // test/core/errors/safe_repository_call_test.dart.
  test('a network error becomes a NetworkFailure with its message', () async {
    final repo = AuthRepositoryImpl(
      remoteDataSource: _FakeAuthRemoteDataSource(
        error: const NetworkException('offline'),
      ),
    );

    final result = await repo.login(params);

    final failure = result.fold((f) => f, (_) => null);
    expect(failure, isA<NetworkFailure>());
    expect(failure!.message, 'offline');
  });
}
