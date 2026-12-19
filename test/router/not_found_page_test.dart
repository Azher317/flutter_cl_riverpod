// Rule: a location no route matches (a bad link) shows the app's own empty
// state in the user's language, with "Go home", which opens Home
// (lib/router/not_found_page.dart).
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/router/not_found_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/nowhere',
  errorPageBuilder: notFoundPage,
  routes: [
    GoRoute(
      path: RouteNames.home,
      builder: (context, state) => const Scaffold(body: Text('start')),
    ),
  ],
);

void main() {
  for (final code in ['ar', 'en', 'ku']) {
    testWidgets('$code: an unknown location says so, in $code, and Go home '
        'opens Home', (tester) async {
      final l10n = lookupAppLocalizations(Locale(code));
      final router = _router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          locale: Locale(code),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(l10n.pageNotFoundTitle), findsOneWidget);
      expect(find.text(l10n.pageNotFoundMessage), findsOneWidget);
      expect(find.textContaining('/nowhere'), findsNothing);

      await tester.tap(find.text(l10n.goHome));
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
    });
  }
}
