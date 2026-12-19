// Rule: one push per tap (lib/core/widgets/push_guard.dart). A quick double
// tap on a row that opens a screen opens it once; once the user is back, the row opens it again; a tap that
// opens nothing blocks the row only for a moment.
import 'package:app/core/widgets/app_list_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Pushes extends NavigatorObserver {
  final List<String?> names = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) names.add(route.settings.name);
  }
}

void main() {
  late _Pushes pushes;

  Future<GoRouter> pump(WidgetTester tester) async {
    pushes = _Pushes();
    final router = GoRouter(
      observers: [pushes],
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: AppListTile(
              title: const Text('open'),
              onTap: () => context.push('/detail'),
            ),
          ),
        ),
        GoRoute(
          path: '/detail',
          name: 'detail',
          builder: (context, state) => const Scaffold(body: Text('detail')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('two taps in the same moment open the screen once', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('open'));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(pushes.names, ['detail']);
  });

  testWidgets('a tap that opens nothing blocks the row only briefly', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppListTile(title: const Text('row'), onTap: () => taps++),
        ),
      ),
    );
    await tester.tap(find.text('row'));
    await tester.tap(find.text('row'));
    expect(taps, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.tap(find.text('row'));
    expect(taps, 2);
    await tester.pumpAndSettle();
  });

  testWidgets('back on the list, the row opens the screen again', (
    tester,
  ) async {
    final router = await pump(tester);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(pushes.names, ['detail', 'detail']);
  });
}
