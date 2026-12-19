import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:app/features/auth/data/models/user_model.dart';
import 'package:app/features/auth/domain/params/login_params.dart';

/// Sign-in with no server, for runs on `env/fake.json` (debug builds only,
/// `ApiDocument.isFake`). It stays in the app: unlike a feature's
/// `datasources/mock/` file it is never the way to reach a real backend, and a
/// release build cannot select it.
///
/// One test account, also in docs/guides/building.md "Run with no backend":
/// phone 0770 123 4567 (international format: +964 770 123 4567), password
/// test1234. Anything else is "wrong phone or password", as the server says.
///
/// [isOffline]: like the real transport, a sign-in is refused at once while
/// the app is offline (the debug-only SIMULATE_OFFLINE switch).
class AuthFakeDataSource implements AuthRemoteDataSource {
  const AuthFakeDataSource({
    this.delay = const Duration(milliseconds: 600),
    this.isOffline = _online,
  });

  static bool _online() => false;

  final bool Function() isOffline;

  /// The test account's phone, as the Iraqi format sends it.
  static const String testPhone = '07701234567';
  static const String testPassword = 'test1234';

  /// How long a sign-in takes, so the button's loading state shows.
  final Duration delay;

  @override
  Future<UserModel> login(
    LoginParams params, {
    Cancellation? cancelToken,
  }) async {
    if (isOffline()) throw const NetworkException('Fake backend: offline');
    await Future<void>.delayed(delay);
    if (cancelToken?.isCancelled ?? false) throw const CancelledException();
    // Both phone formats end in the same ten digits (770 123 4567).
    final digits = params.phone.replaceAll(RegExp(r'\D'), '');
    final samePhone =
        digits.length >= 10 &&
        digits.substring(digits.length - 10) == testPhone.substring(1);
    if (!samePhone || params.password != testPassword) {
      throw const InvalidCredentialsException('Fake backend: wrong account');
    }
    return const UserModel(
      token: 'fake-session-token',
      phoneNumber: testPhone,
      id: 'fake-user-1',
      fullName: 'Test User',
      role: 1,
      createdAt: '2026-01-01T00:00:00Z',
    );
  }
}
