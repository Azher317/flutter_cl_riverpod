// Rules for an ended session (lib/router/redirect.dart, dio_module.dart,
// session_notifier.dart; run 6): a 401 on a signed-in call signs out once,
// the sign-in screen says the session expired, and signing in again returns
// to the screen the user was on; a manual sign-out shows no message and
// opens Home after sign-in; `from` never leads outside the app.
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/network/session_expiry.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart';
import 'package:app/router/redirect.dart';
import 'package:app/router/router_refresh_notifier.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/fakes/auth_fakes.dart';

final _en = lookupAppLocalizations(const Locale('en'));

const _session = AuthSessionEntity(
  token: 't',
  user: UserEntity(
    id: '1',
    role: 0,
    name: 'n',
    phone: '07700000001',
    createdAt: '2026-01-01',
  ),
);

/// Counts sign-outs (each clears the stored session once).
class _Store extends FakeSessionRepository {
  int clears = 0;

  /// A slow secure store: the second 401 arrives while the first sign-out
  /// is still running.
  Duration slowClear = Duration.zero;

  @override
  Future<void> clear() async {
    clears++;
    // Only when asked: a delay runs on the test's fake clock otherwise.
    if (slowClear > Duration.zero) await Future<void>.delayed(slowClear);
    return super.clear();
  }
}

/// Answers every request with [status].
class _Answers implements HttpClientAdapter {
  _Answers(this.status);
  final int status;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      jsonEncode({'message': 'no'}),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A Dio with the app's 401 handling ([SessionExpiry]) answering every
/// call with [status].
Provider<Dio> _dioAnswering(int status) => Provider<Dio>(
  (ref) => Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = _Answers(status)
    ..interceptors.add(SessionExpiry(ref)),
);

/// The app's redirect over three screens: Home, an orders screen and the
/// real sign-in screen.
final _router = Provider<GoRouter>((ref) {
  final refresh = RouterRefreshNotifier(ref);
  final router = GoRouter(
    initialLocation: RouteNames.splash,
    refreshListenable: refresh,
    redirect: (context, state) => routerRedirect(ref, state),
    routes: [
      GoRoute(path: RouteNames.splash, builder: (_, _) => const Scaffold()),
      GoRoute(
        path: RouteNames.home,
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (_, state) =>
            Scaffold(body: Text('order ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (_, state) => LoginScreen(
          reason: state.uri.queryParameters[RouteNames.reasonParam],
        ),
      ),
    ],
  );
  ref
    ..onDispose(refresh.dispose)
    ..onDispose(router.dispose);
  return router;
});

void main() {
  late ProviderContainer container;
  late _Store store;

  Future<GoRouter> pumpSignedIn(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    store = _Store()..cached = _session;
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionRepositoryProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(_router);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          scaffoldMessengerKey: AppMessenger.key,
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
        ),
      ),
    );
    await tester.pump();
    router.go('/orders/42');
    await tester.pumpAndSettle();
    expect(find.text('order 42'), findsOneWidget);
    return router;
  }

  String where(GoRouter router) =>
      router.routerDelegate.currentConfiguration.uri.toString();

  // The sign-in screen has no looping animation, so it settles.
  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle();

  testWidgets('a 401 on a signed-in call: sign-in says the session expired, '
      'and signing in again returns to the same screen', (tester) async {
    final router = await pumpSignedIn(tester);
    final dio = container.read(_dioAnswering(401));

    // Two calls failing together sign out once.
    store.slowClear = const Duration(milliseconds: 50);
    // Real async I/O (Dio's adapter), outside the test's fake clock.
    await tester.runAsync(
      () => Future.wait([
        dio.get<void>('/a').then((_) {}, onError: (_) {}),
        dio.get<void>('/b').then((_) {}, onError: (_) {}),
      ]),
    );
    await settle(tester);

    expect(store.clears, 1);
    expect(container.read(lastSignOutProvider), SignOutReason.expired);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      RouteNames.login,
    );
    expect(find.text(_en.sessionExpired), findsOneWidget);

    container.read(sessionProvider.notifier).setSession(_session);
    await settle(tester);
    expect(where(router), '/orders/42');
    expect(find.text('order 42'), findsOneWidget);
  });

  testWidgets('a manual sign-out: no message, Home after signing in', (
    tester,
  ) async {
    final router = await pumpSignedIn(tester);
    await container.read(sessionProvider.notifier).logout();
    await settle(tester);

    expect(where(router), RouteNames.login);
    expect(find.text(_en.sessionExpired), findsNothing);

    container.read(sessionProvider.notifier).setSession(_session);
    await settle(tester);
    expect(where(router), RouteNames.home);
  });

  testWidgets('the sign-in call\'s own 401 signs nobody out', (tester) async {
    await pumpSignedIn(tester);
    final dio = container.read(_dioAnswering(401));
    await tester.runAsync(
      () => dio
          .post<void>(
            '/login',
            options: Options(extra: {'skipAuthLogout': true}),
          )
          .then((_) {}, onError: (_) {}),
    );
    await settle(tester);
    expect(container.read(isSignedInProvider), isTrue);
  });

  group('from never leads outside the app', () {
    String? afterSignIn(String? from) => appRedirect(
      location: RouteNames.login,
      restoring: false,
      signedIn: true,
      from: from,
    );

    test('an in-app location is followed', () {
      expect(afterSignIn('/orders/42?tab=2'), '/orders/42?tab=2');
    });

    for (final bad in [
      'https://evil.example/x',
      '//evil.example/x',
      r'/\evil.example',
      'javascript:alert(1)',
      'orders/42',
      RouteNames.login,
      RouteNames.splash,
    ]) {
      test('"$bad" opens Home instead', () {
        expect(afterSignIn(bad), RouteNames.home);
      });
    }

    test('an expired session in the middle of a screen asks to come back '
        'to it; a manual sign-out does not', () {
      String? signedOut(SignOutReason reason) => appRedirect(
        location: '/orders/:id',
        here: '/orders/42',
        restoring: false,
        signedIn: false,
        signedOutBy: reason,
      );
      expect(
        signedOut(SignOutReason.expired),
        RouteNames.loginFor(
          reason: RouteNames.reasonExpired,
          from: '/orders/42',
        ),
      );
      expect(signedOut(SignOutReason.manual), RouteNames.login);
    });

    test('a stored session that could not be read: sign-in says so', () {
      expect(
        appRedirect(
          location: RouteNames.splash,
          restoring: false,
          signedIn: false,
          unreadable: true,
        ),
        RouteNames.loginFor(reason: RouteNames.reasonUnreadable),
      );
    });
  });
}
