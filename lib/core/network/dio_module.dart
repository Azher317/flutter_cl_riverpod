import 'package:app/core/config/debug_tools.dart';
import 'package:app/core/network/api_document.dart';
import 'package:app/core/network/api_headers.dart';
import 'package:app/core/network/authenticator.dart';
import 'package:app/core/network/clients_lib.dart';
import 'package:app/core/network/language_header.dart';
import 'package:app/core/network/network_logger.dart';
import 'package:app/core/network/network_timeouts.dart';
import 'package:app/core/network/session_expiry.dart';
import 'package:app/core/observability/app_logger.dart';

part 'dio_module.g.dart';

// keepAlive: App-lifetime service: Dio.
@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final dio = Dio(appDioOptions());

  dio
    ..interceptors.add(LanguageHeader(ref))
    ..interceptors.add(Authenticator(ref))
    // A 401 on a signed-in call ends the session, once (session_expiry.dart).
    ..interceptors.add(SessionExpiry(ref))
    ..interceptors.add(
      InterceptorsWrapper(
        onError: (e, handler) {
          if (!showDebugTools) {
            // Debug and UAT already print every failure through
            // NetworkLogger; prod has no console, so report instead.
            if (e.type == DioExceptionType.cancel) {
              AppLogger.warning(e.message ?? 'Request cancelled');
            } else {
              AppLogger.handle(e, e.stackTrace);
            }
          }
          handler.next(e);
        },
      ),
    );

  if (showDebugTools) {
    // One console line per call; bodies for failed calls (or every call with
    // LOG_BODIES), masked by redact.dart. Headers never print.
    dio.interceptors.add(NetworkLogger());
  }

  ref.onDispose(() => dio.close(force: true));

  return dio;
}

/// The app Dio's base options: server, timeouts ([NetworkTimeouts]) and JSON
/// headers. [baseUrl] is only for tests, which have no server address.
BaseOptions appDioOptions({String baseUrl = ApiDocument.baseUrl}) =>
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: NetworkTimeouts.connect,
      sendTimeout: NetworkTimeouts.send,
      receiveTimeout: NetworkTimeouts.receive,
      headers: {
        ApiHeaders.accept: ApiHeaders.applicationJson,
        ApiHeaders.contentType: ApiHeaders.applicationJson,
      },
    );

extension DioRefX on Ref {
  Dio get dio => read(dioProvider);
}
