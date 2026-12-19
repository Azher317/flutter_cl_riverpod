// The pattern a feature's data source test copies: a saved server answer
// (test/fixtures/auth/) played through FakeHttp, so the real ApiConsumer,
// ApiEnvelope and NetworkErrorMapper parse it. Expected values come from the
// fixture, never from the model.
import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/network/api_consumer.dart';
import 'package:app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:app/features/auth/domain/params/login_params.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_http.dart';
import '../../../../helpers/fixtures.dart';

void main() {
  const params = LoginParams(phone: '07701234567', password: 'secret1');

  test('sign-in parses the server answer and sends the phone and '
      'password', () async {
    final answer = fixture('auth/login_ok.json')! as Map<String, dynamic>;
    final user = answer['data'] as Map<String, dynamic>;
    final http = FakeHttp({'POST /auth/login': FakeReply(200, answer)});
    final source = AuthRemoteDataSourceImpl(DioConsumer(http.dio));

    final model = await source.login(params);

    expect(model.token, user['token']);
    expect(model.id, user['id']);
    expect(model.fullName, user['fullName']);
    expect(model.phoneNumber, user['phoneNumber']);
    expect(model.role, user['role']);
    expect(model.createdAt, user['creationDate']);
    expect(model.image, isNull);

    final sent = http.requests.single;
    expect(sent.data, {'phoneNumber': '07701234567', 'password': 'secret1'});
    // A wrong password must not sign the user out.
    expect(sent.extra['skipAuthLogout'], isTrue);
  });

  test('a 401 on sign-in is wrong credentials, with the server text', () async {
    final answer = fixture('auth/login_wrong_password.json')! as Map;
    final http = FakeHttp({'POST /auth/login': FakeReply(401, answer)});
    final source = AuthRemoteDataSourceImpl(DioConsumer(http.dio));

    await expectLater(
      source.login(params),
      throwsA(
        isA<InvalidCredentialsException>().having(
          (e) => e.message,
          'message',
          answer['message'],
        ),
      ),
    );
  });
}
