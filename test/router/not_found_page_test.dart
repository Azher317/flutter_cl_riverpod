// Rule: a location no route matches shows the Material "Page Not Found" page
// (app bar, the error, a Home button), as go_router 16 drew it. go_router 18
// no longer recognises the app's MaterialApp and would show a plain page.
import 'package:app/router/not_found_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/nowhere',
  errorPageBuilder: notFoundPage,
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const Scaffold(body: Text('start')),
    ),
  ],
);

void main() {
  testWidgets('an unknown location shows the Material not-found page', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Page Not Found'), findsOneWidget);
    expect(find.textContaining('/nowhere'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Home'));
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
  });
}
