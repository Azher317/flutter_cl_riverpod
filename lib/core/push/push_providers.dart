import 'dart:async';

import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/push/push_messaging.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'push_providers.g.dart';

// keepAlive: App-lifetime service: push.
@Riverpod(keepAlive: true)
PushMessaging pushMessaging(Ref ref) => const NoPushMessaging();

// keepAlive: App-lifetime service: push.
@Riverpod(keepAlive: true)
PushTokenRegistrar pushTokenRegistrar(Ref ref) => const NoPushTokenRegistrar();

/// Where a tapped notification wants to go, until the router can take it:
/// it waits while the splash is up and while the user is signed out (then
/// opens after sign-in). `PushHost` opens it and clears it.
// keepAlive: App-lifetime service: push.
@Riverpod(keepAlive: true)
class PendingPushRoute extends _$PendingPushRoute {
  String? _forUser;

  @override
  String? build() => null;

  /// The queued push names an account (a personal push): it never opens
  /// before that user is signed in.
  bool isPersonal() => state != null && _forUser != null;

  /// Queues [route]; [forUser] is the account the push was for, checked
  /// again when it opens (the user who signs in may be another one).
  void open(String route, {String? forUser}) {
    _forUser = forUser;
    state = route;
  }

  /// The queued route, cleared; `null` when there is none, or when it was
  /// for another account than the signed-in one (dropped, logged).
  String? take() {
    final route = state;
    final forUser = _forUser;
    state = null;
    _forUser = null;
    if (route == null || forUser == null) return route;
    final userId = ref.read(currentUserProvider)?.id;
    if (userId != forUser) {
      AppLogger.warning('Push: dropped a notification for another account');
      return null;
    }
    return route;
  }
}

/// The routes a notification may open ([RouteNames.pushTargets]); tests
/// pass their own.
// keepAlive: App-lifetime service: push.
@Riverpod(keepAlive: true)
Set<String> pushTargets(Ref ref) => RouteNames.pushTargets;

/// Pushes that arrived while the app is open, already checked (account,
/// allow-listed route). `PushHost` shows each as an in-app snackbar.
// keepAlive: App-lifetime service: push.
@Riverpod(keepAlive: true)
StreamController<PushMessage> foregroundPushes(Ref ref) {
  final controller = StreamController<PushMessage>.broadcast();
  ref.onDispose(controller.close);
  return controller;
}

/// The push plumbing every app needs, whatever the provider:
///
/// - the device token goes to the backend while signed in (launch, sign-in,
///   token refresh) and is withdrawn right after sign-out;
/// - a tap (app open, in the background, or launched from closed) queues its
///   [PushMessage.route] for `PushHost`, which opens it once the splash is
///   gone and the user is signed in;
/// - a route that is not in [RouteNames.pushTargets] (or not in-app at all)
///   opens Home instead, and is logged;
/// - a push for another account than the signed-in one
///   ([PushMessage.userId]) is dropped, and logged;
/// - a push that arrives while the app is open is passed on, and
///   `PushHost` shows it as an in-app snackbar with "Open"
///   ([foregroundPushesProvider]).
///
/// Started by `PushHost`. With the default [NoPushMessaging] it does
/// nothing.
// keepAlive: App-lifetime service: push.
@Riverpod(keepAlive: true)
class PushController extends _$PushController {
  final _subs = <StreamSubscription<Object?>>[];
  String? _token;

  @override
  void build() {
    final messaging = ref.watch(pushMessagingProvider);
    ref.onDispose(() {
      for (final s in _subs) {
        unawaited(s.cancel());
      }
      _subs.clear();
    });
    ref.listen(isSignedInProvider, (was, now) {
      if (now) {
        unawaited(_register(messaging));
      } else if (was ?? false) {
        unawaited(_unregister());
      }
    });
    Future.microtask(() => _start(messaging));
  }

  Future<void> _start(PushMessaging messaging) async {
    try {
      await messaging.init();
      _subs
        ..add(
          messaging.tokenRefreshes.listen((t) {
            _token = t;
            unawaited(_send(messaging, t));
          }),
        )
        ..add(messaging.taps.listen(_tap))
        ..add(messaging.foreground.listen(_arrived));
      await _register(messaging);
      final initial = await messaging.initialTap();
      if (initial != null && ref.mounted) _tap(initial);
    } on Object catch (e, s) {
      AppLogger.handle(e, s, 'Push: start failed');
    }
  }

  Future<void> _register(PushMessaging messaging) async {
    try {
      final token = await messaging.token();
      if (token == null) return;
      _token = token;
      await _send(messaging, token);
    } on Object catch (e, s) {
      // e.g. no APNs token yet (simulator): the next launch tries again.
      AppLogger.handle(e, s, 'Push: no token');
    }
  }

  Future<void> _send(PushMessaging messaging, String token) async {
    if (!ref.mounted || !ref.read(isSignedInProvider)) return;
    try {
      await ref
          .read(pushTokenRegistrarProvider)
          .register(token: token, platform: messaging.platform);
    } on Object catch (e, s) {
      AppLogger.handle(e, s, 'Push: token not registered');
    }
  }

  Future<void> _unregister() async {
    final token = _token;
    if (token == null) return;
    try {
      await ref.read(pushTokenRegistrarProvider).unregister(token: token);
    } on Object catch (e, s) {
      AppLogger.handle(e, s, 'Push: token not withdrawn');
    }
  }

  void _tap(PushMessage message) {
    if (!ref.mounted || _forAnotherAccount(message)) return;
    final route = _allowed(message.route);
    if (route == null) return;
    ref
        .read(pendingPushRouteProvider.notifier)
        .open(route, forUser: message.userId);
  }

  void _arrived(PushMessage message) {
    if (!ref.mounted || _forAnotherAccount(message)) return;
    ref
        .read(foregroundPushesProvider)
        .add(
          PushMessage(
            title: message.title,
            body: message.body,
            route: _allowed(message.route),
            userId: message.userId,
            data: message.data,
          ),
        );
  }

  /// Signed in as someone else than the push is for. Signed out, it can't be
  /// told yet: `PendingPushRoute.take` checks again after sign-in.
  bool _forAnotherAccount(PushMessage message) {
    final forUser = message.userId;
    if (forUser == null) return false;
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null || userId == forUser) return false;
    AppLogger.warning('Push: dropped a notification for another account');
    return true;
  }

  /// The route to open for [route]: itself when allow-listed, Home (logged)
  /// otherwise, `null` when the push has none.
  String? _allowed(String? route) {
    if (route == null) return null;
    final targets = ref.read(pushTargetsProvider);
    if (RouteNames.isPushTarget(route, targets: targets)) return route;
    AppLogger.warning('Push: route not allowed, opening Home instead');
    return RouteNames.home;
  }
}
