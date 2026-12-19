// Corner radii follow Material 3's shape scale and nothing else (UX step 9,
// decided 2026-12-19; m3.material.io "Shape"): 0, 4, 8, 12, 16, 20, 28, 32,
// 48 and full. The app's containers, overlays and buttons stay at 16.
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the radius tokens are exactly the M3 scale', () {
    expect(
      [
        BorderSize.none,
        BorderSize.extraSmall,
        BorderSize.small,
        BorderSize.medium,
        BorderSize.large,
        BorderSize.largeIncreased,
        BorderSize.extraLarge,
        BorderSize.extraLargeIncreased,
        BorderSize.extraExtraLarge,
      ],
      [0, 4, 8, 12, 16, 20, 28, 32, 48],
    );
    // Full: rounder than any half-height it is used on.
    expect(BorderSize.full, greaterThanOrEqualTo(48));
  });

  test('every themed shape uses a radius on the scale', () {
    final scale = {0.0, 4.0, 8.0, 12.0, 16.0, 20.0, 28.0, 32.0, 48.0};
    final theme = AppTheme.light();
    final shapes = <String, ShapeBorder?>{
      'card': theme.cardTheme.shape,
      'dialog': theme.dialogTheme.shape,
      'sheet': theme.bottomSheetTheme.shape,
      'snackbar': theme.snackBarTheme.shape,
      'list tile': theme.listTileTheme.shape,
      'checkbox': theme.checkboxTheme.shape,
      'filled': theme.filledButtonTheme.style?.shape?.resolve({}),
      'outlined': theme.outlinedButtonTheme.style?.shape?.resolve({}),
      'text': theme.textButtonTheme.style?.shape?.resolve({}),
    };
    for (final MapEntry(:key, :value) in shapes.entries) {
      final radius = (value! as RoundedRectangleBorder).borderRadius
          as BorderRadius;
      for (final r in [
        radius.topLeft,
        radius.topRight,
        radius.bottomLeft,
        radius.bottomRight,
      ]) {
        expect(scale, contains(r.x), reason: key);
      }
    }
  });
}
