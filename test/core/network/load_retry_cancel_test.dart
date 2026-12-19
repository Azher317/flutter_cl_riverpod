// Rule: a provider that loads data throws its Failure from build, so the app
// retry policy (retry_policy.dart, on ProviderScope.retry) retries it only
// when retrying can help (never a lost connection while the app knows it is
// offline: Reachability); and its request is cancelled, silently, when the
// provider is disposed (ref.cancelToken(), ref_cancel.dart).
//
// The provider here follows the documented load pattern through the real
// stack: ApiConsumer -> guard() -> fold, with a fake HTTP adapter.
import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/errors/retry_policy.dart';
import 'package:app/core/errors/safe_repository_call.dart';
import 'package:app/core/network/api_consumer.dart';
import 'package:app/core/network/reachability.dart';
import 'package:app/core/network/ref_cancel.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/observability/error_reporter.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:app/core/utils/either.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every request with [answer]: a status, a Dio error type, or
/// never (until cancelled).
class _Adapter implements HttpClientAdapter {
  _Adapter({this.status, this.errorType, this.hang = false});

  final int? status;
  final DioExceptionType? errorType;
  final bool hang;
  int calls = 0;
  bool sawCancel = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (hang) {
      unawaited(cancelFuture?.then((_) => sawCancel = true));
      return Completer<ResponseBody>().future;
    }
    if (errorType != null) {
      throw DioException(requestOptions: options, type: errorType!);
    }
    return ResponseBody.fromString(
      '{"message": "Gone"}',
      status!,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Repo with SafeRepositoryCall {
  _Repo(this._api);
  final ApiConsumer _api;
  final results = <Either<Failure, int>>[];

  Future<Either<Failure, int>> load({Cancellation? cancelToken}) async {
    final result = await guard(() async {
      await _api.get('/item', cancelToken: cancelToken);
      return 1;
    });
    results.add(result);
    return result;
  }
}

class _Reporter implements ErrorReporter {
  final errors = <Object>[];
  @override
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) => errors.add(error);
  @override
  void log(String message) {}
}

final _repoProvider = Provider<_Repo>((ref) => throw UnimplementedError());

/// The load pattern: fold the Either, throw the Failure from build.
final _itemProvider = FutureProvider.autoDispose<int>((ref) async {
  final result = await ref
      .read(_repoProvider)
      .load(cancelToken: ref.cancelToken());
  return result.fold((failure) => throw failure, (value) => value);
});

void main() {
  late _Reporter reporter;
  setUp(() {
    reporter = _Reporter();
    AppLogger.useReporter(reporter);
  });
  tearDown(() => AppLogger.useReporter(const NoopErrorReporter()));

  ({ProviderContainer container, _Adapter http, _Repo repo}) setUpWith(
    _Adapter http, {
    Reachability? reachability,
  }) {
    final dio = Dio(BaseOptions(baseUrl: 'https://fake.test'))
      ..httpClientAdapter = http;
    final repo = _Repo(DioConsumer(dio, reachability: reachability));
    final container = ProviderContainer.test(
      // As main.dart wires it.
      retry: (count, error) =>
          appRetry(count, error, offline: reachability?.isOffline ?? false),
      overrides: [_repoProvider.overrideWithValue(repo)],
    );
    return (container: container, http: http, repo: repo);
  }

  /// Fake time: lets 20 s of retries pass without waiting.
  Future<void> letTimePass(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  testWidgets('a 404 is not retried: one call, then the error', (tester) async {
    final (:container, :http, repo: _) = setUpWith(_Adapter(status: 404));
    final sub = container.listen(_itemProvider, (_, _) {});
    await letTimePass(tester);

    expect(http.calls, 1);
    final state = sub.read();
    expect(state.isLoading, isFalse);
    expect(state.error, isA<NotFoundFailure>());
    sub.close();
  });

  testWidgets('a timeout is retried 3 times (4 calls), then the error', (
    tester,
  ) async {
    final (:container, :http, repo: _) = setUpWith(
      _Adapter(errorType: DioExceptionType.receiveTimeout),
    );
    final sub = container.listen(_itemProvider, (_, _) {});

    await tester.pump(const Duration(milliseconds: 100));
    expect(http.calls, 1);
    expect(sub.read().isLoading, isTrue); // retrying: still loading

    await letTimePass(tester);
    expect(http.calls, 4);
    final state = sub.read();
    expect(state.isLoading, isFalse);
    expect(state.error, isA<TimeoutFailure>());
    sub.close();
  });

  testWidgets('a lost connection is retried while the app thinks it is '
      'online (4 calls)', (tester) async {
    final (:container, :http, repo: _) = setUpWith(
      _Adapter(errorType: DioExceptionType.connectionError),
    );
    final sub = container.listen(_itemProvider, (_, _) {});
    await letTimePass(tester);

    expect(http.calls, 4);
    expect(sub.read().error, isA<NetworkFailure>());
    sub.close();
  });

  testWidgets('while offline, a lost connection is not retried: one call, '
      'then the no-connection error', (tester) async {
    final reachability = Reachability(
      startOffline: true,
      probe: () async => false,
    );
    addTearDown(reachability.dispose);
    final (:container, :http, repo: _) = setUpWith(
      _Adapter(errorType: DioExceptionType.connectionError),
      reachability: reachability,
    );
    final sub = container.listen(_itemProvider, (_, _) {});
    await letTimePass(tester);

    expect(http.calls, 1);
    final state = sub.read();
    expect(state.isLoading, isFalse);
    expect(state.error, isA<NetworkFailure>());
    sub.close();
  });

  testWidgets('disposing the provider cancels its request, silently', (
    tester,
  ) async {
    final (:container, :http, :repo) = setUpWith(_Adapter(hang: true));
    final sub = container.listen(_itemProvider, (_, _) {});
    await tester.pump(const Duration(milliseconds: 100));
    expect(http.calls, 1);

    sub.close(); // the screen is gone: autoDispose
    await tester.pump(const Duration(milliseconds: 100));

    expect(http.sawCancel, isTrue);
    expect(repo.results, hasLength(1));
    final failure = repo.results.single.fold((f) => f, (_) => null);
    expect(failure, isA<CancelledFailure>());
    expect(failure!.isSilent, isTrue);
    expect(reporter.errors, isEmpty); // nothing logged at error level
    await letTimePass(tester);
    expect(http.calls, 1); // and never retried
  });

  test('a token cancelled before the call: no request at all', () async {
    final http = _Adapter(status: 200);
    final dio = Dio(BaseOptions(baseUrl: 'https://fake.test'))
      ..httpClientAdapter = http;
    final repo = _Repo(DioConsumer(dio));
    final token = Cancellation()..cancel();
    final result = await repo.load(cancelToken: token);
    expect(result.fold((f) => f, (_) => null), isA<CancelledFailure>());
    expect(http.calls, 0);
  });
}
