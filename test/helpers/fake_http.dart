import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// One canned server answer: an HTTP [status] and a JSON [body].
class FakeReply {
  const FakeReply(this.status, [this.body]);

  final int status;
  final Object? body;
}

/// A Dio adapter that plays canned answers instead of reaching a server, so a
/// data source test runs the real stack (ApiConsumer, ApiEnvelope,
/// NetworkErrorMapper) on a real server answer from `test/fixtures/`.
///
/// [replies] is keyed by path (`/auth/login`), or by method and path
/// (`POST /auth/login`) when one path answers several verbs. Every request is
/// kept in [requests] so a test can check what was sent. A request with no
/// reply fails the test.
///
/// ```dart
/// final http = FakeHttp({'/auth/login': FakeReply(200, fixture('auth/login_ok.json'))});
/// final source = AuthRemoteDataSourceImpl(DioConsumer(http.dio));
/// ```
class FakeHttp implements HttpClientAdapter {
  FakeHttp(this.replies) {
    addTearDown(() {
      if (unanswered.isNotEmpty) {
        fail('FakeHttp had no reply for: ${unanswered.join(', ')}');
      }
    });
  }

  final Map<String, FakeReply> replies;
  final List<RequestOptions> requests = [];
  final List<String> unanswered = [];

  /// A Dio that sends through this adapter.
  late final Dio dio = Dio(BaseOptions(baseUrl: 'https://fake.test'))
    ..httpClientAdapter = this;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final path = options.uri.path;
    final reply = replies['${options.method} $path'] ?? replies[path];
    if (reply == null) {
      unanswered.add('${options.method} $path');
      return ResponseBody.fromString('', 599);
    }
    return ResponseBody.fromString(
      reply.body == null ? '' : jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
