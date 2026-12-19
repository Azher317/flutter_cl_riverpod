// Rules for the opt-in tab shell (lib/router/app_shell.dart): phones get a
// bottom bar, tablets a rail; each tab keeps its state; back closes a tab's
// own pages, then goes to the home tab, then closes the app; tapping the
// current tab returns it to its first page.
import 'dart:async';

import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/router/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/pump_app.dart';

class _Counter extends StatefulWidget {
  const _Counter(this.name);

  final String name;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int count = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () => setState(() => count++),
      child: Text('${widget.name} $count'),
    ),
  );
}

GoRouter _router() => GoRouter(
  initialLocation: '/a',
  routes: [
    StatefulShellRoute(
      builder: (context, state, shell) => shell,
      navigatorContainerBuilder: (context, shell, children) => AppShell(
        shell: shell,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'A'),
          NavigationDestination(icon: Icon(Icons.person), label: 'B'),
        ],
        children: children,
      ),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/a', builder: (_, _) => const _Counter('a'))],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/b',
              builder: (_, _) => const _Counter('b'),
              routes: [
                GoRoute(
                  path: 'detail',
                  builder: (_, _) => const Scaffold(body: Text('b detail')),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

Future<GoRouter> _pump(WidgetTester tester, Size size) async {
  setWindowSize(tester, size);
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

int _tab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  testWidgets('phone: a bottom bar; each tab keeps its state', (tester) async {
    await _pump(tester, const Size(390, 844));
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('a 0'));
    await tester.pump();
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(find.text('b 0'), findsOneWidget);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(find.text('a 1'), findsOneWidget);
  });

  testWidgets('tablet: a rail instead of the bottom bar', (tester) async {
    await _pump(tester, const Size(1024, 768));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('back: a page inside a tab closes first, then the tab goes to '
      'the home tab, then the app closes', (tester) async {
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final router = await _pump(tester, const Size(390, 844));
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    unawaited(router.push('/b/detail'));
    await tester.pumpAndSettle();
    expect(find.text('b detail'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('b detail'), findsNothing);
    expect(_tab(tester), 1);
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_tab(tester), 0);
    expect(find.text('a 0'), findsOneWidget);
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(exits, 1);
  });

  testWidgets('tapping the current tab again returns it to its first page', (
    tester,
  ) async {
    final router = await _pump(tester, const Size(390, 844));
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    unawaited(router.push('/b/detail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(find.text('b detail'), findsNothing);
    expect(find.text('b 0'), findsOneWidget);
  });
}
