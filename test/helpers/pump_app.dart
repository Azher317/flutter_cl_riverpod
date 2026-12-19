import 'package:app/core/errors/retry_policy.dart';
import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/theme/app_fonts.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] inside the app's theme and localizations ([locale], by
/// default the language the app opens in: AppConfig.defaultLanguage). [size] sets the window (logical
/// pixels) for layout tests; without it `MediaQuery.sizeOf` is zero, which
/// lays out as a phone. [textScale] is the system font scale (1.0; 2.0 and
/// 3.1 in the large-text sweeps, test/helpers/screen_checks.dart). The theme
/// carries [locale]'s type metrics (Arabic and Kurdish: taller lines, no
/// letter-spacing), as in the app. [messenger] attaches [AppMessenger.key], so snackbars
/// shown through `AppMessenger` / `context.showFailure` appear. [overrides]
/// wrap the app in a root `ProviderScope` (fake repositories and the like),
/// with the app's retry policy.
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  Locale? locale,
  ThemeMode themeMode = ThemeMode.light,
  bool disableAnimations = false,
  Size? size,
  double textScale = 1.0,
  bool messenger = false,
  List<Override> overrides = const [],
}) async {
  if (size != null) setWindowSize(tester, size);
  final shown = locale ?? appDefaultLocale;
  final fonts = AppFontScheme.of(shown);
  final app = MediaQuery(
    data: MediaQueryData(
      size: size ?? Size.zero,
      disableAnimations: disableAnimations,
      textScaler: TextScaler.linear(textScale),
    ),
    child: MaterialApp(
      scaffoldMessengerKey: messenger ? AppMessenger.key : null,
      locale: shown,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(fonts: fonts),
      darkTheme: AppTheme.dark(fonts: fonts),
      themeMode: themeMode,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpWidget(
    overrides.isEmpty
        ? app
        : ProviderScope(retry: appRetry, overrides: overrides, child: app),
  );
  await tester.pump();
}

/// Sizes the test window to [size] logical pixels (at 3×) until the test
/// ends.
void setWindowSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}
