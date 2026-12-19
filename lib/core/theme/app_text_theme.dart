import 'package:app/core/theme/app_fonts.dart';
import 'package:flutter/material.dart';

/// The app's type scale: Material's [TextTheme] with the project's sizes,
/// weights and — via [AppFontScheme] — the right families for the active
/// script.
class AppTextTheme {
  const AppTextTheme._();

  /// The role → family contract: `display*`, `headline*` and `title*` get
  /// [AppFontScheme.display]; `body*` and `label*` keep [AppFontScheme.body]
  /// from the baseline `.apply()`. Sizes and weights are script-agnostic — only
  /// the family changes between locales, except that a scheme's
  /// [AppFontScheme.displayHeight] replaces the display roles' heights.
  static TextTheme build(TextTheme base, AppFontScheme fonts) {
    final t = base.apply(fontFamily: fonts.body);
    final theme = t.copyWith(
      // Display / headline: family only, Material's own metrics are kept.
      displayLarge: t.displayLarge?.copyWith(fontFamily: fonts.display),
      displayMedium: t.displayMedium?.copyWith(fontFamily: fonts.display),
      headlineLarge: t.headlineLarge?.copyWith(fontFamily: fonts.display),
      headlineMedium: t.headlineMedium?.copyWith(fontFamily: fonts.display),
      headlineSmall: t.headlineSmall?.copyWith(fontFamily: fonts.display),
      // Hero text (was living on titleLarge). Kept at 36 for existing screens.
      displaySmall: t.displaySmall?.copyWith(
        fontFamily: fonts.display,
        fontWeight: FontWeight.w700,
        fontSize: 36,
        height: 1.2,
      ),
      titleLarge: t.titleLarge?.copyWith(
        fontFamily: fonts.display,
        fontWeight: FontWeight.w700,
        fontSize: 22,
        height: 1.2,
      ),
      titleMedium: t.titleMedium?.copyWith(
        fontFamily: fonts.display,
        fontWeight: FontWeight.w600,
        height: 1.3,
        fontSize: 18,
      ),
      titleSmall: t.titleSmall?.copyWith(
        fontFamily: fonts.display,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.5,
        letterSpacing: -0.41,
      ),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 16),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 14),
      bodySmall: t.bodySmall?.copyWith(fontSize: 12),
      labelLarge: t.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        fontSize: 14,
      ),
      labelMedium: t.labelMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: t.labelSmall?.copyWith(fontSize: 10, height: 1.2),
    );
    return _joined(_tallBody(_tallDisplay(theme, fonts), fonts), fonts);
  }

  static TextStyle? _height(TextStyle? s, double height) => s?.copyWith(
    height: height,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// [AppFontScheme.displayHeight] on the display, headline and title roles.
  static TextTheme _tallDisplay(TextTheme t, AppFontScheme fonts) {
    final h = fonts.displayHeight;
    if (h == null) return t;
    return t.copyWith(
      displayLarge: _height(t.displayLarge, h),
      displayMedium: _height(t.displayMedium, h),
      displaySmall: _height(t.displaySmall, h),
      headlineLarge: _height(t.headlineLarge, h),
      headlineMedium: _height(t.headlineMedium, h),
      headlineSmall: _height(t.headlineSmall, h),
      titleLarge: _height(t.titleLarge, h),
      titleMedium: _height(t.titleMedium, h),
      titleSmall: _height(t.titleSmall, h),
    );
  }

  /// [AppFontScheme.bodyHeight] on the body roles.
  static TextTheme _tallBody(TextTheme t, AppFontScheme fonts) {
    final h = fonts.bodyHeight;
    if (h == null) return t;
    return t.copyWith(
      bodyLarge: _height(t.bodyLarge, h),
      bodyMedium: _height(t.bodyMedium, h),
      bodySmall: _height(t.bodySmall, h),
    );
  }

  /// Letter-spacing 0 on every role for a joined script
  /// ([AppFontScheme.joinedScript]).
  static TextTheme _joined(TextTheme t, AppFontScheme fonts) =>
      fonts.joinedScript ? t.merge(_zeroSpacing) : t;

  static const TextTheme _zeroSpacing = TextTheme(
    displayLarge: TextStyle(letterSpacing: 0),
    displayMedium: TextStyle(letterSpacing: 0),
    displaySmall: TextStyle(letterSpacing: 0),
    headlineLarge: TextStyle(letterSpacing: 0),
    headlineMedium: TextStyle(letterSpacing: 0),
    headlineSmall: TextStyle(letterSpacing: 0),
    titleLarge: TextStyle(letterSpacing: 0),
    titleMedium: TextStyle(letterSpacing: 0),
    titleSmall: TextStyle(letterSpacing: 0),
    bodyLarge: TextStyle(letterSpacing: 0),
    bodyMedium: TextStyle(letterSpacing: 0),
    bodySmall: TextStyle(letterSpacing: 0),
    labelLarge: TextStyle(letterSpacing: 0),
    labelMedium: TextStyle(letterSpacing: 0),
    labelSmall: TextStyle(letterSpacing: 0),
  );
}
