@Tags(['screenshot'])
library;

import 'package:app/core/errors/failures.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/theme/app_fonts.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/usecase/cached.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/state_ui/app_async_view.dart';
import 'package:app/core/widgets/state_ui/offline_banner.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_screen.dart';

/// The offline banner over a list screen, as the app places it (the
/// MaterialApp builder), in Arabic and English, light and dark:
/// - `cached`: the last good data with "updated X ago" under the banner;
/// - `no-cache`: no saved data, the full no-connection error with Retry.
///
/// Pictures: `build/screens/offline-<state>-<lang>-<theme>.png`. Run after
/// changing the banner:
/// `flutter test --tags screenshot --run-skipped test/screens/offline_screenshot_test.dart`
void main() {
  setUpAll(loadScreenFonts);

  for (final state in ['cached', 'no-cache']) {
    for (final lang in ['ar', 'en']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('offline $state, $lang, ${mode.name}', (tester) async {
          final locale = Locale(lang);
          final fonts = AppFontScheme.of(locale);
          final file = await renderPumped(
            tester,
            screen: 'offline',
            state: '$state-$lang-${mode.name}',
            pump: () => tester.pumpWidget(
              ProviderScope(
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  scaffoldMessengerKey: AppMessenger.key,
                  locale: locale,
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: AppTheme.light(fonts: fonts),
                  darkTheme: AppTheme.dark(fonts: fonts),
                  themeMode: mode,
                  builder: (context, child) =>
                      OfflineBanner(offline: true, child: child!),
                  home: _ListScreen(cached: state == 'cached'),
                ),
              ),
            ),
          );
          expect(file.existsSync(), isTrue);
        });
      }
    }
  }
}

const _rows = ['Northern branch', 'Old city market', 'Airport road'];

class _ListScreen extends ConsumerWidget {
  const _ListScreen({required this.cached});

  final bool cached;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = cached
        ? AsyncData(
            Cached(
              _rows,
              savedAt: clock.now().subtract(const Duration(minutes: 5)),
            ),
          )
        : const AsyncError<Cached<List<String>>>(
            NetworkFailure(''),
            StackTrace.empty,
          );
    Widget list(List<String> rows) => ListView(
      children: [
        for (final row in rows)
          ListTile(title: Text(row), subtitle: const Text('12 items')),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appName)),
      body: AppAsyncView<Cached<List<String>>>(
        value: value,
        skeleton: (_) => list(_rows),
        data: (_, c) => list(c.data),
        onRetry: () {},
      ),
    );
  }
}
