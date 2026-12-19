import 'package:app/core/theme/colors/color_schemes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Labels on filled buttons and status snackbars stay readable in both
/// modes (WCAG 4.5:1). With the brand pinned as primary, dark mode used to
/// keep the seeded dark-mode onPrimary: dark text on a dark green button.
void main() {
  final palettes = {
    'brand': AppColorSchemes.brand,
    'success': AppColorSchemes.success,
    'warning': AppColorSchemes.warning,
    'info': AppColorSchemes.info,
  };

  for (final MapEntry(key: name, value: build) in palettes.entries) {
    for (final b in Brightness.values) {
      test('$name, ${b.name}: onPrimary is readable on primary', () {
        final s = build(b);
        expect(_ratio(s.primary, s.onPrimary), greaterThanOrEqualTo(4.5));
      });
    }
  }
  brandPrimaryReadsOnSurfaces();
}

/// The brand's primary is text too (text buttons, accents on cards): it
/// reads on its own mode's surfaces at 4.5:1 (UX step 9: in dark mode the
/// pinned brand green was 2.65:1 on a card, found by the contrast sweep).
void brandPrimaryReadsOnSurfaces() {
  for (final b in Brightness.values) {
    test('brand, ${b.name}: primary reads on every surface', () {
      final s = AppColorSchemes.brand(b);
      for (final surface in [
        s.surface,
        s.surfaceContainerLowest,
        s.surfaceContainerLow,
        s.surfaceContainer,
      ]) {
        expect(_ratio(s.primary, surface), greaterThanOrEqualTo(4.5));
      }
    });
  }
}

double _ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}
