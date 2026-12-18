@Tags(['screenshot'])
library;

import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/features/home/presentation/screens/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_screen.dart';

/// Renders the Home screen to `build/screens/home-<language>-<theme>.png`, once
/// per language the app ships, in light and dark. Run:
/// `flutter test --tags screenshot --run-skipped test/screens/home_screenshot_test.dart`
void main() {
  setUpAll(loadScreenFonts);

  for (final locale in AppLocalizations.supportedLocales) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('home, ${locale.languageCode}, ${mode.name}', (tester) async {
        final file = await renderScreen(
          tester,
          screen: 'home',
          state: '${locale.languageCode}-${mode.name}',
          child: const HomeScreen(),
          locale: locale,
          themeMode: mode,
        );
        expect(file.existsSync(), isTrue);
      });
    }
  }
}
