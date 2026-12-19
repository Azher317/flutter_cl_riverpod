// Rule: a test never reaches a real server (.claude/rules/testing.md "How").
// Every HTTP request a test makes through dart:io (Dio's IO adapter,
// package:http, network images) is refused, and the test that made it fails
// in its tear-down, even when the app catches the refusal and carries on.
// Flutter's own test binding answers every request with a silent 400, so a
// test that forgot its fake could still pass; this replaces that.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // The binding installs its own silent HttpOverrides when it starts: start it
  // first, then put ours on top.
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _NoNetwork();

  tearDown(() {
    if (_NoNetwork.refused.isEmpty) return;
    final urls = _NoNetwork.refused.join(', ');
    _NoNetwork.refused.clear();
    fail(
      'This test made a real HTTP request ($urls). Tests never call a '
      'server: fake the data source or repository with a provider '
      'override, or answer through FakeHttp (test/helpers/fake_http.dart).',
    );
  });

  await testMain();
}

class _NoNetwork extends HttpOverrides {
  static final List<String> refused = [];

  @override
  HttpClient createHttpClient(SecurityContext? context) => _RefusingClient();
}

/// An [HttpClient] whose every request fails; settings are accepted and
/// ignored so the code under test gets as far as sending.
class _RefusingClient implements HttpClient {
  static const _requests = {
    #open, #openUrl, #get, #getUrl, #post, #postUrl, #put, #putUrl, //
    #delete, #deleteUrl, #head, #headUrl, #patch, #patchUrl,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (!_requests.contains(invocation.memberName)) return null;
    final args = invocation.positionalArguments;
    final url = args.whereType<Uri>().firstOrNull?.toString() ?? args.join(' ');
    _NoNetwork.refused.add(url);
    return Future<HttpClientRequest>.error(
      SocketException('Tests may not reach the network: $url'),
    );
  }
}
