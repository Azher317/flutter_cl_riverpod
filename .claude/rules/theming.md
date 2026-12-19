---
paths:
  - "lib/core/theme/**"
---

# Theming

[app_theme.dart](../../lib/core/theme/app_theme.dart) assembles `ThemeData` in two phases
(component themes that need the app's own `TextTheme` are applied after it exists).
The pieces:

| Concern | File | Notes |
|---|---|---|
| Raw hexes | [colors/app_colors.dart](../../lib/core/theme/colors/app_colors.dart) | Brand + success/warning/info seeds. **Placeholder values** — the only file to edit when rebranding. |
| `ColorScheme`s | [colors/color_schemes.dart](../../lib/core/theme/colors/color_schemes.dart) | `ColorScheme.fromSeed` + pinned `primary`. Light/dark from one call. `primary` is text too: where the brand hex reads under 4.5:1 on the mode's surfaces (a mid-tone brand in dark mode), that mode keeps Material's own tone of the brand ([color_contrast_test.dart](../../test/core/theme/color_contrast_test.dart)). |
| Non-M3 status colours | [extra_colors.dart](../../lib/core/theme/extra_colors.dart) | `AppStatusColors` theme extension; read via `Theme.of(context).appStatusColors`. |
| Per-component styling | [component_themes.dart](../../lib/core/theme/component_themes.dart) | One builder per Material component. Radii come from the private `_AppShapes` tiers, never ad-hoc numbers; overlays from `AppStateLayers`. |
| Type scale | [app_text_theme.dart](../../lib/core/theme/app_text_theme.dart) | `display*`/`headline*`/`title*` get the display face; `body*`/`label*` the body face. |
| Font families | [app_fonts.dart](../../lib/core/theme/app_fonts.dart) | `AppFontScheme.of(locale)` picks Latin, Arabic or Kurdish faces; wired in [app.dart](../../lib/app.dart). Names must match `pubspec.yaml` `family:` keys exactly. A new font must have every letter of the languages that use it: [font_coverage_test.dart](../../test/core/theme/font_coverage_test.dart) fails otherwise. |
| Spacing / radii / durations | [sizes.dart](../../lib/core/utils/constants/sizes.dart) | `Insets`, `BorderSize`, `IconSize`, `BorderWidth`, `Time`. Use these, not magic numbers. |

## The look: one brand, the platform's own controls ("Option A")

- Everything is the brand's Material 3 look on both platforms, except the
  controls iOS users expect, which the shared widgets switch by themselves:
  `AppSwitch`, `showConfirmDialog` / `showInfoDialog`, the spinners
  (`.adaptive`), the date and time pickers (iOS wheel), the back arrow
  (`Icons.adaptive`). Screens never branch on the platform for these.
- **State layers** (`AppStateLayers`): hover 8 %, focus 10 %, pressed 10 %,
  dragged 16 %, set as `overlayColor` in each component theme.
- **Radii** (`BorderSize`): Material 3's scale only, 0 / 4 / 8 / 12 / 16 / 20 /
  28 / 32 / 48 / full. The brand's containers, overlays and buttons are 16.
- **Arabic and Kurdish text** (`AppFontScheme.arabic` / `.kurdish`):
  letter-spacing 0 on every role, body line height 1.7, display roles 1.9.
- **Smallest text is `bodySmall` (12).** Never `labelSmall` (10) for text
  (`check_arch.sh`): thin glyphs, Arabic most of all, are mostly blended
  edge pixels and measure under 4.5:1 on screen even in a colour that passes
  on paper (Linux CI caught 3.8:1 on `onSurfaceVariant`).
- **Touch targets** at least 48 × 48 (`MaterialTapTargetSize.padded`; draw
  smaller, never tap smaller, `check_arch.sh` blocks `shrinkWrap`); buttons
  have a minimum height, never a maximum; icon-only buttons have a `tooltip`.
- iOS renders: `test/screens/platform_controls_screenshot_test.dart` writes
  `*-ios-*.png` next to the Android ones.

Shortcuts: `context.theme`, `context.colorScheme`, `context.textTheme`
([theme_extentions.dart](../../lib/core/utils/extensions/theme_extentions.dart)).
