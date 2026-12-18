import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/network/api_consumer.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records the last request and answers `{"data": {"done": true}}`.
class _RecordingAdapter implements HttpClientAdapter {
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromString(
      jsonEncode({
        'data': {'done': true},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'patch sends a PATCH with its body and returns the unwrapped data',
    () async {
      final adapter = _RecordingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;

      final result = await DioConsumer(
        dio,
      ).patch('/tasks/7', data: {'done': true});

      expect(adapter.last?.method, 'PATCH');
      expect(adapter.last?.path, '/tasks/7');
      expect(adapter.last?.data, {'done': true});
      expect(result, {'done': true});
    },
  );
}
