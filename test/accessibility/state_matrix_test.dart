// Every state of the shared state widgets, in Arabic and English, light and
// dark (UX step 9): AppAsyncView (loading, data, empty, error, refresh
// failed), the paged list (first load, error, next page failed, empty, end)
// and the offline banner (offline, server unreachable). Each is laid out
// without an error, shows what that state promises, and its text meets the
// contrast guideline. Renders: test/screens/shared_states_screenshot_test.dart.
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/widgets/state_ui/app_skeleton.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/core/widgets/state_ui/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/screen_checks.dart';
import '../helpers/state_screens.dart';

const _phone = Size(390, 844);

/// What a state must show, as finders in [l10n]'s language.
Map<String, Finder Function(AppLocalizations l10n)> _asyncShows = {
  'loading': (_) => find.byType(AppSkeleton),
  'data': (_) => find.text('Northern branch'),
  'empty': (l10n) => find.byType(EmptyState),
  'error': (l10n) => find.byType(DefaultErrorWidget),
  // The rows stay, the failure is a snackbar.
  'refresh-failed': (_) => find.byType(SnackBar),
};

Map<String, Finder Function(AppLocalizations l10n)> _pagedShows = {
  'first-load': (_) => find.byType(AppSkeleton),
  'error': (_) => find.byType(DefaultErrorWidget),
  'next-page-error': (l10n) => find.text(l10n.retry),
  'empty': (l10n) => find.text(l10n.noItemsFoundError),
  'end': (l10n) => find.text(l10n.listEnd),
};

Future<void> _check(WidgetTester tester, Finder shows) async {
  expect(tester.takeException(), isNull);
  expect(shows, findsWidgets);
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  for (final locale in sweepLocales) {
    final l10n = lookupAppLocalizations(locale);
    for (final mode in sweepThemes) {
      final tag = '${locale.languageCode}, ${mode.name}';

      for (final state in asyncStates) {
        testWidgets('AppAsyncView $state ($tag)', (tester) async {
          final semantics = tester.ensureSemantics();
          await pumpApp(
            tester,
            ProviderScope(child: AsyncStateScreen(state)),
            locale: locale,
            themeMode: mode,
            size: _phone,
            messenger: true,
          );
          // Load, then (refresh-failed) refresh, fail and show the snackbar.
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 300));
          }
          await _check(tester, _asyncShows[state]!(l10n));
          semantics.dispose();
        });
      }

      for (final state in pagedStates) {
        testWidgets('paged list $state ($tag)', (tester) async {
          final semantics = tester.ensureSemantics();
          await pumpApp(
            tester,
            PagedStateScreen(state),
            locale: locale,
            themeMode: mode,
            size: _phone,
          );
          await tester.pump(const Duration(milliseconds: 600));
          if (state == 'next-page-error' || state == 'end') {
            await tester.drag(
              find.byType(Scrollable).first,
              const Offset(0, -2000),
            );
            await tester.pump(const Duration(milliseconds: 600));
          }
          await _check(tester, _pagedShows[state]!(l10n));
          semantics.dispose();
        });
      }

      for (final serverDown in [false, true]) {
        final name = serverDown ? 'server unreachable' : 'offline';
        testWidgets('offline banner: $name ($tag)', (tester) async {
          final semantics = tester.ensureSemantics();
          await pumpApp(
            tester,
            OfflineBanner(
              offline: true,
              serverDown: serverDown,
              child: const ProviderScope(child: AsyncStateScreen('data')),
            ),
            locale: locale,
            themeMode: mode,
            size: _phone,
          );
          await tester.pump(const Duration(milliseconds: 600));
          await _check(
            tester,
            find.text(
              serverDown ? l10n.serverUnreachableBanner : l10n.offlineBanner,
            ),
          );
          semantics.dispose();
        });
      }
    }
  }
}
