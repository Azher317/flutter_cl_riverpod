// Arabic and Kurdish text (UX step 9, decided 2026-12-19): letters join, so
// every text role has letter-spacing 0 (Material's Latin tracking and the
// theme's −0.41 on titleSmall pull the joins apart), and body text gets a
// taller line (1.7; headlines already had 1.9) for the dots and marks above
// and below. English keeps its own metrics. Checked on the theme as the app
// sees it, inside MaterialApp, where Flutter's "tall" geometry for these
// locales is merged in.
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/theme/app_fonts.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<TextTheme> _textTheme(WidgetTester tester, String lang) async {
  late TextTheme result;
  final locale = Locale(lang);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(fonts: AppFontScheme.of(locale)),
      home: Builder(
        builder: (context) {
          result = Theme.of(context).textTheme;
          return const SizedBox();
        },
      ),
    ),
  );
  return result;
}

Map<String, TextStyle?> _roles(TextTheme t) => {
  'displayLarge': t.displayLarge,
  'displayMedium': t.displayMedium,
  'displaySmall': t.displaySmall,
  'headlineLarge': t.headlineLarge,
  'headlineMedium': t.headlineMedium,
  'headlineSmall': t.headlineSmall,
  'titleLarge': t.titleLarge,
  'titleMedium': t.titleMedium,
  'titleSmall': t.titleSmall,
  'bodyLarge': t.bodyLarge,
  'bodyMedium': t.bodyMedium,
  'bodySmall': t.bodySmall,
  'labelLarge': t.labelLarge,
  'labelMedium': t.labelMedium,
  'labelSmall': t.labelSmall,
};

void main() {
  for (final lang in ['ar', 'ku']) {
    testWidgets('$lang: letter-spacing 0 on every role', (tester) async {
      final roles = _roles(await _textTheme(tester, lang));
      for (final MapEntry(:key, :value) in roles.entries) {
        expect(value?.letterSpacing ?? 0, 0, reason: key);
      }
    });

    testWidgets('$lang: body text 1.7 tall, headlines still 1.9', (
      tester,
    ) async {
      final t = await _textTheme(tester, lang);
      for (final s in [t.bodyLarge, t.bodyMedium, t.bodySmall]) {
        expect(s?.height, 1.7);
      }
      expect(t.headlineSmall?.height, 1.9);
    });
  }

  testWidgets('en keeps the Latin metrics', (tester) async {
    final t = await _textTheme(tester, 'en');
    expect(t.titleSmall?.letterSpacing, -0.41);
    expect(t.bodyMedium?.height, isNot(1.7));
  });
}
