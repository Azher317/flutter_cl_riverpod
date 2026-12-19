import 'dart:io';

import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:dio/dio.dart';

/// The single place raw transport errors are classified into the app's own
/// exception vocabulary. Pure and side-effect-free — no interceptors, no UI,
/// no logging. `DioConsumer` calls [toException] in its `on DioException`
/// catch so no data source ever repeats this switch.
///
/// Endpoint-specific meaning (e.g. login's 401 == wrong credentials) is NOT
/// handled here — that stays in the feature's data source, which catches the
/// generic app exception this produces and reinterprets it.
abstract class NetworkErrorMapper {
  const NetworkErrorMapper._();

  /// The longest wait a `Retry-After` header may ask for.
  static const maxRetryAfter = Duration(hours: 1);

  /// Generic transport classification, identical for every endpoint.
  static Exception toException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const RequestTimeoutException();
      case DioExceptionType.connectionError:
        return const NetworkException('Connection error');
      case DioExceptionType.badResponse:
        return _fromStatus(e);
      case DioExceptionType.cancel:
        // Deliberate (a superseded page, a closed screen): never shown.
        return const CancelledException();
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        if (e.error is SocketException) {
          return const NetworkException('No internet connection');
        }
        return const ServerException('');
    }
  }

  static Exception _fromStatus(DioException e) {
    // Carry only the backend's own short message (or empty), and only for a
    // 4xx. Generic wording is localized by the UI (`localizeFailure`). A 5xx
    // never carries the server's text: it can be a crash page with headers
    // or tokens in it.
    final status = e.response?.statusCode ?? 0;
    final retryAfter = parseRetryAfter(
      e.response?.headers.value(HttpHeaders.retryAfterHeader),
    );
    if (status == 503) return MaintenanceException(retryAfter: retryAfter);
    if (status >= 500 || status < 400) return const ServerException('');

    final message = messageFrom(e) ?? '';
    switch (status) {
      case 400:
        final fields = ApiEnvelope.fieldErrors(e.response?.data);
        return fields.isEmpty
            ? BadRequestException(message)
            : ValidationException(message, fieldErrors: fields);
      case 401:
        return UnauthorizedException(message);
      case 403:
        return ForbiddenException(message);
      case 404:
        return NotFoundException(message);
      case 409:
        return ConflictException(message);
      case 422:
        return ValidationException(
          message,
          fieldErrors: ApiEnvelope.fieldErrors(e.response?.data),
        );
      case 426:
        return const UpdateRequiredException();
      case 429:
        return RateLimitedException(retryAfter: retryAfter);
      default:
        // An unclassified 4xx (410, 413, …) is a request the server won't
        // take as sent.
        return BadRequestException(message);
    }
  }

  /// The backend's own error message, or `null` when it didn't send one.
  /// How it is read depends on the backend: see [ApiEnvelope.errorMessage].
  static String? messageFrom(DioException e) =>
      ApiEnvelope.errorMessage(e.response?.data);

  /// A `Retry-After` header value: whole seconds (`120`) or an HTTP date
  /// (`Wed, 21 Oct 2026 07:28:00 GMT`). `null` when missing, unreadable or
  /// already past; capped at [maxRetryAfter].
  static Duration? parseRetryAfter(String? value, {DateTime? now}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    Duration? wait;
    final seconds = int.tryParse(text);
    if (seconds != null) {
      wait = Duration(seconds: seconds);
    } else {
      try {
        wait = HttpDate.parse(text).difference(now ?? DateTime.now());
      } on Object {
        return null;
      }
    }
    if (wait <= Duration.zero) return null;
    return wait > maxRetryAfter ? maxRetryAfter : wait;
  }
}
