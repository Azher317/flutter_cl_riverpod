import 'dart:io';

import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/errors/network_error_mapper.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final options = RequestOptions(path: '/x');

  DioException badResponse(int status, {Object? data}) => DioException(
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: status, data: data),
    type: DioExceptionType.badResponse,
  );

  group('NetworkErrorMapper.toException: one row per Dio type', () {
    final rows = <DioExceptionType, TypeMatcher<Exception>>{
      DioExceptionType.connectionTimeout: isA<RequestTimeoutException>(),
      DioExceptionType.sendTimeout: isA<RequestTimeoutException>(),
      DioExceptionType.receiveTimeout: isA<RequestTimeoutException>(),
      DioExceptionType.transformTimeout: isA<RequestTimeoutException>(),
      DioExceptionType.connectionError: isA<NetworkException>(),
      // Was ServerException (shown as "server error"): a cancel is silent now.
      DioExceptionType.cancel: isA<CancelledException>(),
      DioExceptionType.badCertificate: isA<ServerException>(),
      DioExceptionType.unknown: isA<ServerException>(),
    };
    for (final MapEntry(key: type, value: matcher) in rows.entries) {
      test('$type', () {
        expect(
          NetworkErrorMapper.toException(
            DioException(requestOptions: options, type: type),
          ),
          matcher,
        );
      });
    }

    test('unknown + SocketException -> NetworkException', () {
      final e = NetworkErrorMapper.toException(
        DioException(
          requestOptions: options,
          // type defaults to DioExceptionType.unknown
          error: const SocketException('offline'),
        ),
      );
      expect(e, isA<NetworkException>());
    });
  });

  group('NetworkErrorMapper.toException: one row per status', () {
    const body = {'message': 'From the server'};
    // status -> (kind, message it carries: the server text, '' or none).
    final rows = <int, (TypeMatcher<Exception>, String?)>{
      400: (isA<BadRequestException>(), 'From the server'),
      401: (isA<UnauthorizedException>(), 'From the server'),
      403: (isA<ForbiddenException>(), 'From the server'),
      404: (isA<NotFoundException>(), 'From the server'),
      409: (isA<ConflictException>(), 'From the server'),
      // Unclassified 4xx: the bad-request kind with the filtered message.
      410: (isA<BadRequestException>(), 'From the server'),
      413: (isA<BadRequestException>(), 'From the server'),
      422: (isA<ValidationException>(), 'From the server'),
      426: (isA<UpdateRequiredException>(), null),
      429: (isA<RateLimitedException>(), null),
      500: (isA<ServerException>(), ''),
      502: (isA<ServerException>(), ''),
      503: (isA<MaintenanceException>(), null),
    };
    for (final MapEntry(key: status, value: (matcher, message))
        in rows.entries) {
      test('$status', () {
        final e = NetworkErrorMapper.toException(
          badResponse(status, data: body),
        );
        expect(e, matcher);
        if (message != null) expect((e as dynamic).message, message);
      });
    }

    test('no backend message -> empty (presenter localizes by type)', () {
      final e = NetworkErrorMapper.toException(badResponse(400));
      expect((e as BadRequestException).message, isEmpty);
    });

    test('a 5xx never carries the server text', () {
      final e = NetworkErrorMapper.toException(
        badResponse(
          500,
          data: {'message': 'NullReference at Foo, Authorization: Bearer abc'},
        ),
      );
      expect((e as ServerException).message, isEmpty);
      final html = NetworkErrorMapper.toException(
        badResponse(502, data: '<html>Bearer abc</html>'),
      );
      expect((html as ServerException).message, isEmpty);
    });

    test('422 carries the field errors', () {
      final e = NetworkErrorMapper.toException(
        badResponse(
          422,
          data: {
            'message': 'Check the form',
            'errors': {
              'phone': ['Already used'],
            },
          },
        ),
      );
      expect((e as ValidationException).fieldErrors, {'phone': 'Already used'});
    });

    test('400 with field errors -> ValidationException, without -> '
        'BadRequestException', () {
      final withFields = NetworkErrorMapper.toException(
        badResponse(
          400,
          data: {
            'errors': {'name': 'Too short'},
          },
        ),
      );
      expect(withFields, isA<ValidationException>());
      expect((withFields as ValidationException).fieldErrors, {
        'name': 'Too short',
      });
      expect(
        NetworkErrorMapper.toException(badResponse(400, data: body)),
        isA<BadRequestException>(),
      );
    });

    test('429 and 503 read Retry-After', () {
      DioException withHeader(int status) => DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: status,
          headers: Headers.fromMap({
            'retry-after': ['30'],
          }),
        ),
        type: DioExceptionType.badResponse,
      );
      final limited = NetworkErrorMapper.toException(withHeader(429));
      expect(
        (limited as RateLimitedException).retryAfter,
        const Duration(seconds: 30),
      );
      final down = NetworkErrorMapper.toException(withHeader(503));
      expect(
        (down as MaintenanceException).retryAfter,
        const Duration(seconds: 30),
      );
      expect(
        (NetworkErrorMapper.toException(
          badResponse(429),
        ) as RateLimitedException).retryAfter,
        isNull,
      );
    });
  });

  group('NetworkErrorMapper.parseRetryAfter', () {
    final now = DateTime.utc(2026, 12, 19, 10);
    Duration? parse(String? v) =>
        NetworkErrorMapper.parseRetryAfter(v, now: now);

    test('seconds', () {
      expect(parse('120'), const Duration(seconds: 120));
      expect(parse(' 5 '), const Duration(seconds: 5));
    });

    test('an HTTP date', () {
      expect(
        parse('Sat, 19 Dec 2026 10:05:00 GMT'),
        const Duration(minutes: 5),
      );
    });

    test('missing -> null', () {
      expect(parse(null), isNull);
      expect(parse(''), isNull);
    });

    test('garbage or already past -> null', () {
      expect(parse('soon'), isNull);
      expect(parse('-5'), isNull);
      expect(parse('0'), isNull);
      expect(parse('Fri, 18 Dec 2026 10:00:00 GMT'), isNull);
    });

    test('over 1 hour -> capped at 1 hour', () {
      expect(parse('86400'), const Duration(hours: 1));
      expect(parse('Sun, 20 Dec 2026 10:00:00 GMT'), const Duration(hours: 1));
    });
  });

  group('NetworkErrorMapper.messageFrom', () {
    test('reads {message} from a map body', () {
      expect(
        NetworkErrorMapper.messageFrom(
          badResponse(400, data: {'message': 'bad'}),
        ),
        'bad',
      );
    });

    test('reads {error: {message}} from a nested body', () {
      expect(
        NetworkErrorMapper.messageFrom(
          badResponse(
            400,
            data: {
              'error': {'message': 'nested'},
            },
          ),
        ),
        'nested',
      );
    });

    test('never returns a plain string body', () {
      expect(
        NetworkErrorMapper.messageFrom(badResponse(400, data: 'oops')),
        isNull,
      );
    });

    test('never returns markup or an over-long message', () {
      expect(
        NetworkErrorMapper.messageFrom(
          badResponse(400, data: {'message': '<html>crash</html>'}),
        ),
        isNull,
      );
      expect(
        NetworkErrorMapper.messageFrom(
          badResponse(400, data: {'message': 'x' * 201}),
        ),
        isNull,
      );
    });

    test('null when the backend sent no message', () {
      expect(NetworkErrorMapper.messageFrom(badResponse(400)), isNull);
    });
  });
}
