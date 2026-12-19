import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_sizes.dart';

/// Pumps one screen in [locale] and [themeMode], at [size], with the system
/// text scale [textScale]. Each screen test file has one.
typedef ScreenPump = Future<void> Function(
  WidgetTester tester, {
  required Locale locale,
  required ThemeMode themeMode,
  required Size size,
  required double textScale,
});

/// The languages and themes every screen is swept in: one right-to-left and
/// one left-to-right language, light and dark.
const sweepLocales = [Locale('ar'), Locale('en')];
const sweepThemes = [ThemeMode.light, ThemeMode.dark];

/// The accessibility guideline sweep (UX step 9, decided 2026-12-19): every
/// screen, in Arabic and English, light and dark, meets Flutter's
/// tap-target (Android 48 × 48, iOS 44 × 44), labelled-tap-target and
/// text-contrast guidelines. One test per language and theme, so a failure
/// names them. [pump] shows the screen in a state worth checking (usually
/// with data).
void guidelineSweep(String screen, ScreenPump pump) {
  for (final locale in sweepLocales) {
    for (final mode in sweepThemes) {
      testWidgets('$screen meets the tap-target, label and contrast '
          'guidelines (${locale.languageCode}, ${mode.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(
          tester,
          locale: locale,
          themeMode: mode,
          size: phoneSizes.values.first,
          textScale: 1,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }
}

/// Large text (UX step 9): [screen] at system text scale [scale] (2.0 for
/// every screen; 3.1, iOS's largest accessibility size, for the main ones)
/// shows without overflow at every phone size, in Arabic and English.
void textScaleSweep(String screen, ScreenPump pump, {double scale = 2.0}) {
  for (final locale in sweepLocales) {
    for (final MapEntry(key: name, value: size) in phoneSizes.entries) {
      testWidgets('$screen at text scale $scale: no overflow '
          '(${locale.languageCode}, $name)', (tester) async {
        await pump(
          tester,
          locale: locale,
          themeMode: ThemeMode.light,
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
