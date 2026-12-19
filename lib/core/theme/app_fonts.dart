import 'package:flutter/material.dart';

/// Font families declared under `fonts:` in pubspec.yaml.
///
/// ───────────────────────────────────────────────────────────────────────────
/// ⚠️  PLACEHOLDER FONTS — template defaults, not brand fonts.
///
/// These four families exist so a fresh clone looks finished out of the box.
/// Replace them with the real brand fonts: edit the constants here, the
/// `fonts:` block in pubspec.yaml, and the .ttf files in assets/fonts/. The
/// names below must match the `family:` keys in pubspec.yaml
/// character-for-character.
///
/// The role split (display vs body) and the script split (Latin vs Arabic)
/// live in [AppFontScheme], below.
/// ───────────────────────────────────────────────────────────────────────────
///
/// ── If you want ONE font for both English and Arabic ───────────────────────
/// Pick a family that carries both Latin and Arabic glyphs (Noto Sans Arabic,
/// Cairo, IBM Plex Sans Arabic, Almarai). Then either:
///   a) keep one constant here, e.g. `static const String primary = 'Cairo';`
///      and point both [AppFontScheme.latin] and [AppFontScheme.arabic] at
///      `AppFontScheme(display: primary, body: primary)`; or
///   b) delete [AppFontScheme] entirely and go back to a plain
///      `fontFamily: AppFonts.primary` in `AppTheme._build` and
///      `AppTheme._textTheme`, dropping the `fonts` parameter from both.
///
/// ── If you want TWO fonts (one display, one body) for BOTH languages ───────
/// Keep two constants here and make the two schemes the same instance:
///   `static const AppFontScheme arabic = latin;`
/// Nothing else changes — [AppTheme] and the widgets never name a family
/// directly, they only ever read roles off `TextTheme`.
class AppFonts {
  const AppFonts._();

  // ── Latin ────────────────────────────────────────────────────────────────
  static const String playfairDisplay = 'PlayfairDisplay';
  static const String workSans = 'WorkSans';

  // ── Arabic ───────────────────────────────────────────────────────────────
  static const String arefRuqaa = 'ArefRuqaa';
  static const String tajawal = 'Tajawal';
  // new_app:kurdish-start

  // ── Kurdish (Sorani) ─────────────────────────────────────────────────────
  // Tajawal has no ک ی ە ێ ۆ ڵ ڕ گ چ ژ ھ; Vazirmatn has them all and the
  // same low-contrast look and 400/500/700 weights.
  static const String vazirmatn = 'Vazirmatn';
  // new_app:kurdish-end
}

/// Which family plays which typographic role, for one script.
///
/// Two axes, kept apart: the *role* axis (display vs body) is these fields, the
/// *script* axis (Latin vs Arabic) is the named instances. `AppTheme` maps the
/// roles onto Flutter's `TextTheme`, so no widget ever names a font family —
/// widgets read `Theme.of(context).textTheme.*` and get the right font for the
/// active locale for free.
///
/// See [AppFonts] above for how to collapse this to one or two fonts total.
@immutable
class AppFontScheme {
  /// Used by `display*`, `headline*` and `title*` styles.
  final String display;

  /// Used by `body*` and `label*` styles, and as `ThemeData.fontFamily` — the
  /// app-wide default for anything that doesn't resolve a `TextTheme` role.
  final String body;

  /// Line height for every [display] role, or null to keep each role's own
  /// height (Latin). Set it when the display face draws below its declared
  /// descent: Aref Ruqaa's final م and ي reach 0.35 em under the baseline but
  /// its metrics allow 0.24, so at the roles' 1.2 the stroke runs into the
  /// line below (a section heading touched its subtitle). Spread evenly
  /// ([TextLeadingDistribution.even]), 1.9 leaves 0.46 em under the baseline,
  /// enough to clear Tajawal's high dots on the next line.
  final double? displayHeight;

  /// Line height for the `body*` roles, or null to keep Material's (Latin).
  /// Arabic and Sorani need more room than Latin: dots and marks sit above
  /// and below the letters, and a paragraph at Latin's 1.4 reads cramped.
  final double? bodyHeight;

  /// A joined (cursive) script: Arabic letters connect, so every role gets
  /// letter-spacing 0. Any other value pulls the joins apart; Material's
  /// type scale (and the `tall` geometry Flutter adds for these locales)
  /// carries Latin tracking of 0.1–0.5, and titleSmall sets −0.41.
  final bool joinedScript;

  const AppFontScheme({
    required this.display,
    required this.body,
    this.displayHeight,
    this.bodyHeight,
    this.joinedScript = false,
  });

  static const double _arefRuqaaHeight = 1.9;

  /// Body text in Arabic script: 1.7, about 20 % above Material's Latin
  /// 1.33–1.5.
  static const double _arabicBodyHeight = 1.7;

  static const AppFontScheme latin = AppFontScheme(
    display: AppFonts.playfairDisplay,
    body: AppFonts.workSans,
  );

  static const AppFontScheme arabic = AppFontScheme(
    display: AppFonts.arefRuqaa,
    body: AppFonts.tajawal,
    displayHeight: _arefRuqaaHeight,
    bodyHeight: _arabicBodyHeight,
    joinedScript: true,
  );

  // new_app:kurdish-start
  /// Kurdish Sorani: the Arabic display face (it has every Sorani letter) and
  /// Vazirmatn for body text, which Tajawal can't draw.
  static const AppFontScheme kurdish = AppFontScheme(
    display: AppFonts.arefRuqaa,
    body: AppFonts.vazirmatn,
    displayHeight: _arefRuqaaHeight,
    bodyHeight: _arabicBodyHeight,
    joinedScript: true,
  );
  // new_app:kurdish-end

  /// Arabic-script locales take [arabic] (Sorani its own scheme); everything
  /// else falls back to [latin]. A null locale means "follow the system",
  /// which also lands on [latin] — the safe default, since the Latin faces
  /// degrade more gracefully than an Arabic display face does on Latin text.
  /// test/core/theme/font_coverage_test.dart checks that each shipped
  /// language's strings are covered by its scheme's fonts.
  static AppFontScheme of(Locale? locale) => switch (locale?.languageCode) {
    'ckb' || 'ku' => kurdish, // new_app:kurdish
    'ar' || 'ckb' || 'ku' || 'fa' || 'ur' => arabic,
    _ => latin,
  };
}
