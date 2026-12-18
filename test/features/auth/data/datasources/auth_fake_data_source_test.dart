import 'package:app/core/errors/exceptions.dart';
import 'package:app/features/auth/data/datasources/fake/auth_fake_data_source.dart';
import 'package:app/features/auth/domain/params/login_params.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const source = AuthFakeDataSource(delay: Duration.zero);

  test('the test account signs in, in the Iraqi format', () async {
    final user = await source.login(
      const LoginParams(phone: '07701234567', password: 'test1234'),
    );
    expect(user.token, isNotEmpty);
    expect(user.toEntity().phone, '07701234567');
  });

  test('the test account signs in, in the international format', () async {
    final user = await source.login(
      const LoginParams(phone: '+9647701234567', password: 'test1234'),
    );
    expect(user.token, isNotEmpty);
  });

  test('a wrong password is "wrong phone or password"', () {
    expect(
      source.login(const LoginParams(phone: '07701234567', password: 'nope12')),
      throwsA(isA<InvalidCredentialsException>()),
    );
  });

  test('another phone is "wrong phone or password"', () {
    expect(
      source.login(
        const LoginParams(phone: '07809999999', password: 'test1234'),
      ),
      throwsA(isA<InvalidCredentialsException>()),
    );
  });
}
