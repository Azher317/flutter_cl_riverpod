import 'dart:async';

import 'package:app/core/session/session_notifier.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A 401 on a signed-in call (not the login call, which passes
/// `extra: {'skipAuthLogout': true}`) ends the session through
/// `Session.expire()`: the sign-in screen says it expired, and signing in
/// again returns to the same screen. Exactly once, however many calls fail
/// together: the others wait for that one sign-out. Not a refresh-token
/// flow; our backends have none.
class SessionExpiry extends Interceptor {
  SessionExpiry(this._ref);

  final Ref _ref;
  Completer<void>? _pending;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final is401 =
        err.response?.statusCode == 401 &&
        err.requestOptions.extra['skipAuthLogout'] != true;
    final pending = _pending;
    if (is401 && pending != null) {
      await pending.future;
    } else if (is401 && _ref.read(sessionProvider).value != null) {
      final mine = _pending = Completer<void>();
      try {
        await _ref.read(sessionProvider.notifier).expire();
      } finally {
        mine.complete();
        _pending = null;
      }
    }
    handler.next(err);
  }
}
