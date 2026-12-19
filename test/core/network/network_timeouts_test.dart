// Rule: a stuck request gives up in seconds (connect 15 s, send 30 s,
// receive 30 s); an upload gets 120 s to send its body
// (lib/core/network/network_timeouts.dart, dio_module.dart).
import 'package:app/core/network/api_consumer.dart';
import 'package:app/core/network/dio_module.dart';
import 'package:app/core/network/network_timeouts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';

void main() {
  test('the app Dio: connect 15 s, send 30 s, receive 30 s', () {
    final options = appDioOptions(baseUrl: 'https://fake.test');
    expect(options.connectTimeout, const Duration(seconds: 15));
    expect(options.sendTimeout, const Duration(seconds: 30));
    expect(options.receiveTimeout, const Duration(seconds: 30));
  });

  test('an upload call sends with 120 s; a plain call keeps 30 s', () async {
    final http = FakeHttp({'/up': const FakeReply(200, {})});
    http.dio.options = appDioOptions(baseUrl: 'https://fake.test');
    final api = DioConsumer(http.dio);

    await api.post('/up', data: {}, extra: NetworkTimeouts.upload());
    expect(http.requests.last.sendTimeout, const Duration(seconds: 120));

    await api.post(
      '/up',
      data: {},
      extra: NetworkTimeouts.upload({'skipAuthLogout': true}),
    );
    expect(http.requests.last.sendTimeout, const Duration(seconds: 120));
    expect(http.requests.last.extra['skipAuthLogout'], isTrue);

    await api.post('/up', data: {});
    expect(http.requests.last.sendTimeout, const Duration(seconds: 30));
  });
}
