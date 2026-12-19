import 'dart:async';

import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/errors/network_error_mapper.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/network/dio_module.dart';
import 'package:app/core/network/network_timeouts.dart';
import 'package:app/core/network/reachability.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'api_consumer.g.dart';

/// The app's HTTP surface. Data sources call these verbs and get back the
/// response payload, already unwrapped by [ApiEnvelope.data]; they never
/// touch Dio. This replaces the
/// old Retrofit `@RestApi` clients.
///
/// `extra` is forwarded to the request (used for `{'skipAuthLogout': true}` on
/// the login call). `cancelToken` (from `ref.cancelToken()`) stops the request
/// when its provider is disposed; it then throws `CancelledException`. The bearer token is attached automatically by the
/// `Authenticator` interceptor in `dio_module.dart`, so there is no
/// `requiresToken` flag here.
abstract class ApiConsumer {
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  });

  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  });

  Future<dynamic> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  });

  Future<dynamic> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  });

  Future<dynamic> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  });

  // NOTE: multipart uploads (via `FormData`) go here when a real endpoint needs
  // them — one more case routed through `_send`. Mark the call with
  // `extra: NetworkTimeouts.upload()` (network_timeouts.dart): it gets 120 s
  // to send its body instead of 30 s. The existing
  // `MultipartFile`/`XFile` JsonConverters under `network/convertors/` still
  // apply since `MultipartFile` is a Dio type.
}

/// The single choke point where a raw transport error becomes an app exception:
/// [_send] is the only `on DioException` catch in the whole codebase.
///
/// It also tells [reachability] what each request showed (a connection error,
/// or any answer from the server). A write (POST, PUT, PATCH, DELETE) while
/// the app is offline first checks the server once, right away
/// ([Reachability.recheck], 3 s at most, one check shared by parallel
/// writes): if it answers, the app is online and the write is sent; if not,
/// the write is refused with [NetworkException] before sending. Nothing is
/// queued, and a write is never retried by itself. A [NetworkException]
/// says whether only our server is down ([NetworkException.serverDown]).
class DioConsumer implements ApiConsumer {
  const DioConsumer(this._dio, {this._reachability});

  final Dio _dio;
  final Reachability? _reachability;

  Future<dynamic> _send(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  }) async {
    final reachability = _reachability;
    if (method != 'GET' &&
        reachability != null &&
        reachability.isOffline &&
        !await reachability.recheck()) {
      throw NetworkException(
        'Offline: the write was not sent',
        serverDown: reachability.serverDown,
      );
    }
    final dioToken = cancelToken == null ? null : CancelToken();
    if (cancelToken != null) {
      if (cancelToken.isCancelled) throw const CancelledException();
      unawaited(cancelToken.whenCancelled.then((_) => dioToken!.cancel()));
    }
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: dioToken,
        options: Options(
          method: method,
          extra: extra,
          sendTimeout: NetworkTimeouts.sendFor(extra),
        ),
      );
      _reachability?.answered();
      return ApiEnvelope.data(response.data);
    } on DioException catch (e) {
      final error = NetworkErrorMapper.toException(e);
      if (error is NetworkException) {
        _reachability?.connectionFailed();
        if (_reachability?.serverDown ?? false) {
          throw NetworkException(error.message, serverDown: true);
        }
      } else if (e.response != null) {
        _reachability?.answered();
      }
      throw error;
    }
  }

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  }) => _send(
    'GET',
    path,
    queryParameters: queryParameters,
    extra: extra,
    cancelToken: cancelToken,
  );

  @override
  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  }) => _send(
    'POST',
    path,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
    cancelToken: cancelToken,
  );

  @override
  Future<dynamic> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  }) => _send(
    'PUT',
    path,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
    cancelToken: cancelToken,
  );

  @override
  Future<dynamic> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  }) => _send(
    'PATCH',
    path,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
    cancelToken: cancelToken,
  );

  @override
  Future<dynamic> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? extra,
    Cancellation? cancelToken,
  }) => _send(
    'DELETE',
    path,
    data: data,
    queryParameters: queryParameters,
    extra: extra,
    cancelToken: cancelToken,
  );
}

@riverpod
ApiConsumer apiConsumer(Ref ref) =>
    DioConsumer(ref.dio, reachability: ref.watch(reachabilityProvider));
