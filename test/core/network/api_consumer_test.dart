import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/network/api_consumer.dart';
import 'package:app/core/network/reachability.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records each Reachability report.
class _Reports extends Reachability {
  _Reports({super.startOffline, bool serverBack = false, super.internet})
    : super(
        probe: () async {
          probes++;
          return serverBack;
        },
      );
  static int probes = 0;
  final seen = <String>[];
  @override
  void answered() => seen.add('answered');
  @override
  void connectionFailed() => seen.add('connectionFailed');
}

/// Records the last request and answers `{"data": {"done": true}}`, or fails
/// with [errorType] / answers [status].
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.errorType, this.status = 200});
  final DioExceptionType? errorType;
  final int status;
  RequestOptions? last;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    calls++;
    if (errorType != null) {
      throw DioException(requestOptions: options, type: errorType!);
    }
    return ResponseBody.fromString(
      jsonEncode({
        'data': {'done': true},
      }),
      status,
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

      final result = await DioConsumer(dio)
          .patch('/tasks/7', data: {'done': true});

      expect(adapter.last?.method, 'PATCH');
      expect(adapter.last?.path, '/tasks/7');
      expect(adapter.last?.data, {'done': true});
      expect(result, {'done': true});
    },
  );

  // Rule: a write is refused before it is sent while the app is offline
  // (no queue, no retry); reads still go out, and each request tells
  // Reachability what it saw (api_consumer.dart).
  group('offline', () {
    for (final (verb, send)
        in <(String, Future<dynamic> Function(DioConsumer))>[
          ('POST', (api) => api.post('/tasks', data: {'a': 1})),
          ('PUT', (api) => api.put('/tasks/7', data: {'a': 1})),
          ('PATCH', (api) => api.patch('/tasks/7', data: {'a': 1})),
          ('DELETE', (api) => api.delete('/tasks/7')),
        ]) {
      test('a $verb is refused with no request sent', () async {
        final adapter = _RecordingAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
          ..httpClientAdapter = adapter;
        final offline = _Reports(startOffline: true);
        addTearDown(offline.dispose);

        await expectLater(
          send(DioConsumer(dio, reachability: offline)),
          throwsA(isA<NetworkException>()),
        );
        expect(adapter.calls, 0);
      });
    }

    test('a GET is still sent', () async {
      final adapter = _RecordingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
      final offline = _Reports(startOffline: true);
      addTearDown(offline.dispose);

      expect(await DioConsumer(dio, reachability: offline).get('/tasks'), {
        'done': true,
      });
      expect(adapter.calls, 1);
      expect(offline.seen, ['answered']);
    });

    test('a connection error reports the connection lost; a 4xx reports '
        'the server reached', () async {
      final reports = _Reports();
      addTearDown(reports.dispose);
      Future<void> run(_RecordingAdapter adapter) async {
        final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
          ..httpClientAdapter = adapter;
        try {
          await DioConsumer(dio, reachability: reports).get('/tasks');
        } on Object catch (_) {}
      }

      await run(_RecordingAdapter(errorType: DioExceptionType.connectionError));
      await run(_RecordingAdapter(status: 404));
      expect(reports.seen, ['connectionFailed', 'answered']);
    });
  });

  // Rule: a write about to be refused while offline checks the server once,
  // right away; it is sent when the server answers (no 10 s wait), refused
  // when it doesn't; parallel writes share one check. With only the server
  // down, the refusal says so (api_consumer.dart, reachability.dart).
  group('offline write checks the server first', () {
    setUp(() => _Reports.probes = 0);

    test('the server is back: the write is sent at once', () async {
      final adapter = _RecordingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
      final r = _Reports(startOffline: true, serverBack: true);
      addTearDown(r.dispose);

      final watch = Stopwatch()..start();
      expect(await DioConsumer(dio, reachability: r).post('/tasks'), {
        'done': true,
      });
      expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
      expect(adapter.calls, 1);
      expect(_Reports.probes, 1);
      expect(r.isOffline, isFalse);
    });

    test('the server still down: refused, one probe, nothing sent', () async {
      final adapter = _RecordingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
      final r = _Reports(startOffline: true);
      addTearDown(r.dispose);

      await expectLater(
        DioConsumer(dio, reachability: r).post('/tasks'),
        throwsA(
          isA<NetworkException>().having(
            (e) => e.serverDown,
            'serverDown',
            false,
          ),
        ),
      );
      expect(adapter.calls, 0);
      expect(_Reports.probes, 1);
    });

    test('two writes at once: one probe', () async {
      final adapter = _RecordingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
      final r = _Reports(startOffline: true, serverBack: true);
      addTearDown(r.dispose);
      final api = DioConsumer(dio, reachability: r);

      await Future.wait([api.post('/a'), api.put('/b')]);
      expect(_Reports.probes, 1);
      expect(adapter.calls, 2);
    });

    test('only the server down: the refusal says so', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = _RecordingAdapter();
      final r = _Reports(startOffline: true, internet: () async => true);
      addTearDown(r.dispose);

      await expectLater(
        DioConsumer(dio, reachability: r).delete('/tasks/1'),
        throwsA(
          isA<NetworkException>().having(
            (e) => e.serverDown,
            'serverDown',
            true,
          ),
        ),
      );
    });
  });
}
