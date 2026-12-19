// Material 3 state layers (UX step 9, decided 2026-12-19; m3.material.io
// "States"): every interactive component shows its overlay at hover 8 %,
// focus 10 %, pressed 10 %, dragged 16 %, and nothing when idle. It used to
// be one flat 12 % for every state.
import 'package:app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _expected = <WidgetState, double>{
  WidgetState.hovered: 0.08,
  WidgetState.focused: 0.10,
  WidgetState.pressed: 0.10,
  WidgetState.dragged: 0.16,
};

void _check(String what, WidgetStateProperty<Color?>? overlay) {
  expect(overlay, isNotNull, reason: what);
  expect(overlay!.resolve({}), isNull, reason: '$what idle');
  for (final MapEntry(key: state, value: opacity) in _expected.entries) {
    final colour = overlay.resolve({state});
    expect(colour, isNotNull, reason: '$what ${state.name}');
    expect(colour!.a, closeTo(opacity, 0.002), reason: '$what ${state.name}');
  }
}

void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    final b = theme.brightness.name;
    test('$b: buttons, checkbox and switch use the M3 opacities', () {
      _check('$b filled', theme.filledButtonTheme.style?.overlayColor);
      _check('$b outlined', theme.outlinedButtonTheme.style?.overlayColor);
      _check('$b text', theme.textButtonTheme.style?.overlayColor);
      _check('$b icon', theme.iconButtonTheme.style?.overlayColor);
      _check('$b checkbox', theme.checkboxTheme.overlayColor);
      _check('$b switch', theme.switchTheme.overlayColor);
    });

    test('$b: plain ink (list rows) uses the same opacities', () {
      expect(theme.hoverColor.a, closeTo(0.08, 0.002));
      expect(theme.focusColor.a, closeTo(0.10, 0.002));
      expect(theme.splashColor.a, closeTo(0.10, 0.002));
      expect(theme.highlightColor.a, closeTo(0.10, 0.002));
    });
  }
}
