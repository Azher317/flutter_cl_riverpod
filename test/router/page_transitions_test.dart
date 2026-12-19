// Rules for moving between screens (lib/router/page_transitions.dart,
// app_theme.dart): pages move the way the phone does (Android predictive
// back, the iOS slide with edge swipe-back), slide from the reading side in
// Arabic, take no time when the user turned animations off, and only a
// full-screen dialog page fades.
import 'dart:async';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/router/page_transitions.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) =>
          appPage(context, state, const Scaffold(body: Text('first'))),
    ),
    GoRoute(
      path: '/second',
      pageBuilder: (context, state) =>
          appPage(context, state, const Scaffold(body: Text('second'))),
    ),
    GoRoute(
      path: '/dialog',
      pageBuilder: (context, state) => appPage(
        context,
        state,
        const Scaffold(body: Text('dialog')),
        fullscreenDialog: true,
      ),
    ),
  ],
);

Future<GoRouter> _pump(
  WidgetTester tester, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
}) async {
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) =>
            Directionality(textDirection: direction, child: child!),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// The left edge of the screen holding [text], on screen.
double _left(WidgetTester tester, String text) => tester
    .getTopLeft(
      find.ancestor(of: find.text(text), matching: find.byType(Scaffold)),
    )
    .dx;

void main() {
  test('the theme gives each platform its own page transition', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final builders = theme.pageTransitionsTheme.builders;
      expect(
        builders[TargetPlatform.android],
        isA<PredictiveBackPageTransitionsBuilder>(),
      );
      expect(
        builders[TargetPlatform.iOS],
        isA<CupertinoPageTransitionsBuilder>(),
      );
    }
  });

  testWidgets('Android: a page uses the predictive-back transition', (
    tester,
  ) async {
    final router = await _pump(tester);
    unawaited(router.push('/second'));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_PredictiveBackGestureDetector',
      ),
      findsWidgets,
    );
    expect(find.byType(CupertinoPageTransition), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('iOS: a page slides in from the right, and the edge swipe '
      'takes it back', (tester) async {
    final router = await _pump(tester);
    unawaited(router.push('/second'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CupertinoPageTransition), findsWidgets);
    expect(_left(tester, 'second'), greaterThan(0));
    await tester.pumpAndSettle();

    final swipe = await tester.startGesture(const Offset(5, 300));
    for (var i = 0; i < 20; i++) {
      await swipe.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await swipe.up();
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    expect(find.text('first'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('iOS, right to left: a page slides in from the left', (
    tester,
  ) async {
    final router = await _pump(tester, direction: TextDirection.rtl);
    unawaited(router.push('/second'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_left(tester, 'second'), lessThan(0));
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('animations off: a push and a pop take no time', (tester) async {
    final router = await _pump(tester, reduceMotion: true);
    unawaited(router.push('/second'));
    await tester.pump();
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(_left(tester, 'second'), 0);
    expect(find.text('first'), findsNothing);

    router.pop();
    await tester.pump();
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.text('second'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a full-screen dialog page fades in, it does not slide', (
    tester,
  ) async {
    final router = await _pump(tester);
    unawaited(router.push('/dialog'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('dialog'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    expect(_left(tester, 'dialog'), 0);
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
