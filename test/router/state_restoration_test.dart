// Rule: when Android ends the app in the background (process death), it
// comes back on the screen the user was on (lib/app.dart, app_router.dart,
// page_transitions.dart): the app and the router are restorable, every page
// has a restoration id, and the restored location waits on the splash while
// the session restores, then opens (redirect.dart).
import 'package:app/app.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/router/app_router.dart';
import 'package:app/router/page_transitions.dart';
import 'package:app/router/redirect.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/fakes/auth_fakes.dart';

/// While true, the session is still being read at launch.
bool _restoring = false;

/// An app wired like lib/app.dart: a new router each launch.
class _App extends StatefulWidget {
  const _App();

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  final refresh = ChangeNotifier();
  late final GoRouter router = GoRouter(
    initialLocation: RouteNames.splash,
    restorationScopeId: 'router',
    refreshListenable: refresh,
    redirect: (context, state) => appRedirect(
      location: state.matchedLocation,
      here: state.uri.toString(),
      from: state.uri.queryParameters[RouteNames.fromParam],
      restoring: _restoring,
      signedIn: true,
    ),
    routes: [
      for (final (path, text) in [
        (RouteNames.splash, 'splash'),
        (RouteNames.home, 'home'),
        ('/second', 'second'),
      ])
        GoRoute(
          path: path,
          pageBuilder: (context, state) =>
              appPage(context, state, Scaffold(body: Text(text))),
        ),
    ],
  );

  @override
  void dispose() {
    router.dispose();
    refresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(restorationScopeId: 'app', routerConfig: router);
}

void main() {
  setUp(() => _restoring = false);

  testWidgets('the app and its router are restorable', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionRepositoryProvider.overrideWithValue(FakeSessionRepository()),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    expect(router.routerDelegate.builder.restorationScopeId, isNotNull);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pump();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.restorationScopeId, isNotNull);

    // Let the app's own timers (splash, reachability) run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('every page has a restoration id', (tester) async {
    late Page<void> page;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) =>
              page = appPage(context, state, const SizedBox()),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(page.restorationId, isNotNull);
  });

  testWidgets('after process death the app reopens on the same screen, '
      'once the session is read', (tester) async {
    await tester.pumpWidget(
      const RootRestorationScope(restorationId: 'root', child: _App()),
    );
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    tester.state<_AppState>(find.byType(_App)).router.go('/second');
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);

    // The OS ends the app; on relaunch the session is read again first.
    _restoring = true;
    await tester.restartAndRestore();
    expect(find.text('splash'), findsOneWidget);

    _restoring = false;
    final state = tester.state<_AppState>(find.byType(_App));
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    state.refresh.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  });
}
