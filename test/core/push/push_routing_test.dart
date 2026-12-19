// Rules for where a notification leads (lib/core/push/, docs/guides/push.md):
// a tap while signed out follows the app's sign-in mode (none: opens at once;
// required: kept, opened after sign-in; guest: opens at once unless the screen
// needs an account or the push names a user, then sign-in once and open
// after); a route that is not allow-listed opens Home; a push for another
// account than the signed-in one is dropped; a push that arrives while the
// app is open shows as the app's own snackbar with "Open".
import 'dart:async';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/push/push_host.dart';
import 'package:app/core/push/push_messaging.dart';
import 'package:app/core/push/push_providers.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

final _en = lookupAppLocalizations(const Locale('en'));

UserEntity _user(String id) => UserEntity(
  id: id,
  role: 0,
  name: 'n',
  phone: '07700000001',
  createdAt: '2026-01-01',
);

class _Messaging implements PushMessaging {
  // Closed in tearDown.
  // ignore: close_sinks
  final taps_ = StreamController<PushMessage>.broadcast();
  // ignore: close_sinks
  final foreground_ = StreamController<PushMessage>.broadcast();

  @override
  Future<void> init() async {}

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();

  @override
  Stream<PushMessage> get foreground => foreground_.stream;

  @override
  Stream<PushMessage> get taps => taps_.stream;

  @override
  Future<PushMessage?> initialTap() async => null;

  @override
  String get platform => 'ios';
}

/// The signed-in user, set by the test (`null`: signed out).
class _User extends Notifier<UserEntity?> {
  @override
  UserEntity? build() => null;

  void set(UserEntity? user) => state = user;
}

final _userState = NotifierProvider<_User, UserEntity?>(_User.new);

void main() {
  late _Messaging messaging;
  late ValueNotifier<String> location;
  late List<String> opened;

  Future<ProviderContainer> pumpHost(
    WidgetTester tester, {
    UserEntity? user,
    String at = RouteNames.home,
    SignInMode mode = SignInMode.required,
    Set<String> signedInOnly = const {},
  }) async {
    messaging = _Messaging();
    location = ValueNotifier(at);
    opened = [];
    addTearDown(messaging.taps_.close);
    addTearDown(messaging.foreground_.close);
    await pumpApp(
      tester,
      Consumer(
        builder: (context, ref, _) => PushHost(
          routeChanges: location,
          location: () => location.value,
          open: (route) {
            opened.add(route);
            location.value = route;
          },
          mode: mode,
          signedInOnly: signedInOnly,
          child: const SizedBox(),
        ),
      ),
      locale: const Locale('en'),
      messenger: true,
      overrides: [
        pushMessagingProvider.overrideWithValue(messaging),
        pushTargetsProvider.overrideWithValue({'/', '/orders/:id'}),
        currentUserProvider.overrideWith((ref) => ref.watch(_userState)),
        isSignedInProvider.overrideWith((ref) => ref.watch(_userState) != null),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PushHost)),
    );
    container.read(_userState.notifier).set(user);
    await tester.pump();
    return container;
  }

  Future<void> tap(WidgetTester tester, PushMessage message) async {
    messaging.taps_.add(message);
    await tester.pump();
    await tester.pump();
  }

  /// Signs [user] in; the sign-in screen gives way to Home.
  Future<void> signIn(
    WidgetTester tester,
    ProviderContainer container,
    UserEntity user,
  ) async {
    container.read(_userState.notifier).set(user);
    location.value = RouteNames.home;
    await tester.pump();
  }

  testWidgets('a sign-in-required app: a tap while signed out waits on '
      'sign-in, then opens after sign-in', (tester) async {
    final container = await pumpHost(tester, at: RouteNames.login);
    await tap(tester, const PushMessage(route: '/orders/42'));
    expect(opened, isEmpty);
    expect(container.read(pendingPushRouteProvider), '/orders/42');

    await signIn(tester, container, _user('1'));
    expect(opened, ['/orders/42']);
    expect(container.read(pendingPushRouteProvider), isNull);
  });

  testWidgets('a guest app: a screen that needs an account opens sign-in '
      'once, then the screen after sign-in', (tester) async {
    final container = await pumpHost(
      tester,
      mode: SignInMode.guest,
      signedInOnly: {'/orders/:id'},
    );
    await tap(tester, const PushMessage(route: '/orders/42'));
    expect(opened, [RouteNames.login]);
    // Back on Home without signing in: sign-in is not opened a second time.
    location.value = RouteNames.home;
    await tester.pump();
    expect(opened, [RouteNames.login]);

    await signIn(tester, container, _user('1'));
    expect(opened, [RouteNames.login, '/orders/42']);
  });

  testWidgets('a guest app: a public screen opens at once, no sign-in', (
    tester,
  ) async {
    final container = await pumpHost(
      tester,
      mode: SignInMode.guest,
      signedInOnly: {'/account'},
    );
    await tap(tester, const PushMessage(route: '/orders/42'));
    expect(opened, ['/orders/42']);
    expect(container.read(pendingPushRouteProvider), isNull);
  });

  testWidgets('a guest app: a push for one user asks to sign in, and opens '
      'only for that user', (tester) async {
    final container = await pumpHost(tester, mode: SignInMode.guest);
    await tap(tester, const PushMessage(route: '/orders/42', userId: '1'));
    expect(opened, [RouteNames.login]);

    await signIn(tester, container, _user('1'));
    expect(opened, [RouteNames.login, '/orders/42']);
  });

  testWidgets('a guest app: a push for one user is dropped when someone '
      'else signs in', (tester) async {
    final container = await pumpHost(tester, mode: SignInMode.guest);
    await tap(tester, const PushMessage(route: '/orders/42', userId: '2'));
    expect(opened, [RouteNames.login]);

    await signIn(tester, container, _user('1'));
    expect(opened, [RouteNames.login]);
    expect(container.read(pendingPushRouteProvider), isNull);
  });

  testWidgets('an app without sign-in opens a tap at once', (tester) async {
    await pumpHost(tester, mode: SignInMode.none);
    await tap(tester, const PushMessage(route: '/orders/42'));
    expect(opened, ['/orders/42']);
  });

  testWidgets('signed in: a tap opens at once', (tester) async {
    await pumpHost(tester, user: _user('1'));
    await tap(tester, const PushMessage(route: '/orders/42', userId: '1'));
    expect(opened, ['/orders/42']);
  });

  testWidgets('a route that is not allow-listed opens Home', (tester) async {
    await pumpHost(tester, user: _user('1'), at: '/orders/7');
    for (final bad in ['/admin/delete-all', 'https://evil.example/x', '//x']) {
      opened.clear();
      await tap(tester, PushMessage(route: bad));
      expect(opened, [RouteNames.home], reason: bad);
      location.value = '/orders/7';
    }
  });

  testWidgets('a push for another account is dropped', (tester) async {
    await pumpHost(tester, user: _user('1'));
    await tap(tester, const PushMessage(route: '/orders/42', userId: '2'));
    expect(opened, isEmpty);
  });

  testWidgets('a push for another account tapped while signed out is '
      'dropped when someone else signs in', (tester) async {
    final container = await pumpHost(tester, at: RouteNames.login);
    await tap(tester, const PushMessage(route: '/orders/42', userId: '2'));
    await signIn(tester, container, _user('1'));
    expect(opened, isEmpty);
    expect(container.read(pendingPushRouteProvider), isNull);
  });

  testWidgets('a push while the app is open: the app\'s snackbar with '
      '"Open", which opens it', (tester) async {
    await pumpHost(tester, user: _user('1'));
    messaging.foreground_.add(
      const PushMessage(
        title: 'Order 42',
        body: 'On its way',
        route: '/orders/42',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Order 42'), findsOneWidget);
    expect(opened, isEmpty);
    // Let the snackbar finish sliding in before tapping it.
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text(_en.pushOpen));
    await tester.pump();
    expect(opened, ['/orders/42']);
  });

  testWidgets('a push for another account while the app is open shows '
      'nothing', (tester) async {
    await pumpHost(tester, user: _user('1'));
    messaging.foreground_.add(
      const PushMessage(title: 'Order 42', route: '/orders/42', userId: '2'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Order 42'), findsNothing);
  });
}
