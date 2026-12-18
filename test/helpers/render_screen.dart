import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/kurdish/kurdish_cupertino_localization_delegate.dart'; // new_app:kurdish
import 'package:app/core/l10n/kurdish/kurdish_material_localization_delegate.dart'; // new_app:kurdish
import 'package:app/core/l10n/kurdish/kurdish_widget_localization_delegate.dart'; // new_app:kurdish
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/theme/app_fonts.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Renders screens to PNG files inside a widget test, to compare with their
/// design images (`design/screens/phone/<name>.jpg`). Not golden tests: nothing
/// is compared automatically and nothing is committed.
///
/// A test file that uses it is tagged, so plain `flutter test` and
/// bin/gates.sh skip it (dart_test.yaml marks the tag as skipped; it does not
/// exclude it, so `--tags screenshot --run-skipped` still runs it):
///
/// ```dart
/// @Tags(['screenshot'])
/// library;
///
/// void main() {
///   setUpAll(loadScreenFonts);
///   testWidgets('account', (tester) async {
///     await renderScreen(tester, screen: 'login', state: 'data',
///         child: const LoginScreen(), overrides: [...]);
///   });
/// }
/// ```
///
/// Run: `flutter test --tags screenshot --run-skipped test/screens/<file>`. The pictures
/// land in `build/screens/<screen>-<state>.png`.

/// iPhone 16: 393x852 logical pixels at 3x, with its status bar and home
/// indicator insets.
const screenshotSize = Size(393, 852);
const _pixelRatio = 3.0;
const _topInset = 59.0;
const _bottomInset = 34.0;

/// Loads every font the app bundles and every icon font its packages ship
/// (MaterialIcons, CupertinoIcons), from FontManifest.json.
/// Without it flutter_test draws all text and icons as boxes. Call it once in
/// `setUpAll`.
Future<void> loadScreenFonts() async {
  await initializeDateFormatting();
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font
        in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// Pumps [child] as the whole app shows it (the app theme in [themeMode],
/// [locale] with its fonts and direction, iPhone 16 size and insets), lets it
/// load for [wait], then writes build/screens/[screen]-[state].png and returns
/// that file. [locale] defaults to the language the app opens in
/// (AppConfig.defaultLanguage).
///
/// [wait] is pumped as fixed steps, never `pumpAndSettle`: a loading skeleton
/// animates forever. For the loading state pass a short [wait] and a
/// repository that never answers. [overrides] are the fakes or the mock data
/// the screen reads.
Future<File> renderScreen(
  WidgetTester tester, {
  required String screen,
  required String state,
  required Widget child,
  List<Override> overrides = const [],
  Duration wait = const Duration(seconds: 2),
  Size? tabletSize,
  Locale? locale,
  ThemeMode themeMode = ThemeMode.light,
}) {
  final shown = locale ?? appDefaultLocale;
  final fonts = AppFontScheme.of(shown);
  final app = MaterialApp(
    debugShowCheckedModeBanner: false,
    scaffoldMessengerKey: AppMessenger.key,
    locale: shown,
    localizationsDelegates: const [
      ...AppLocalizations.localizationsDelegates,
      KurdishMaterialLocalizations.delegate, // new_app:kurdish
      KurdishWidgetLocalizations.delegate, // new_app:kurdish
      KurdishCupertinoLocalizations.delegate, // new_app:kurdish
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.light(fonts: fonts),
    darkTheme: AppTheme.dark(fonts: fonts),
    themeMode: themeMode,
    home: child,
  );
  return renderPumped(
    tester,
    screen: screen,
    state: state,
    wait: wait,
    tabletSize: tabletSize,
    pump: () =>
        tester.pumpWidget(ProviderScope(overrides: overrides, child: app)),
  );
}

/// Like [renderScreen], for a screen a test harness pumps itself (in its own
/// router or provider container): [pump] pumps it, at the window this sets up
/// (pass [screenshotSize] where the harness asks for a size). The whole window
/// is captured.
Future<File> renderPumped(
  WidgetTester tester, {
  required String screen,
  required String state,
  required Future<void> Function() pump,
  Duration wait = const Duration(seconds: 2),
  Size? tabletSize,
}) async {
  // flutter_test paints no shadows by default; cards would look flat next to
  // the design. Turned back on before the test ends (the test checks it).
  debugDisableShadows = false;
  // No debug banner, even from a harness's own MaterialApp.
  WidgetsApp.debugAllowBannerOverride = false;
  try {
    await pump();
    // Set after pump: a harness may size the window itself.
    if (tabletSize == null) {
      _iPhoneView(tester);
    } else {
      _tabletView(tester, tabletSize);
    }
    await _pumpFor(tester, wait);

    // Images decode on real time: let them, then draw the frame with them.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(milliseconds: 100));

    final root = tester.binding.rootElement!;
    final bytes = await tester.runAsync(() async {
      final image = await captureImage(root);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    final file = File('build/screens/$screen-$state.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
    return file;
  } finally {
    debugDisableShadows = true;
    WidgetsApp.debugAllowBannerOverride = true;
  }
}

void _iPhoneView(WidgetTester tester) {
  tester.view
    ..physicalSize = screenshotSize * _pixelRatio
    ..devicePixelRatio = _pixelRatio
    ..padding = const FakeViewPadding(
      top: _topInset * _pixelRatio,
      bottom: _bottomInset * _pixelRatio,
    )
    ..viewPadding = const FakeViewPadding(
      top: _topInset * _pixelRatio,
      bottom: _bottomInset * _pixelRatio,
    );
  addTearDown(tester.view.reset);
}

/// A tablet window of [size] logical pixels at 1x (for example a size from
/// `tabletSizes`), with the iPad's 24 status bar and 20 home indicator.
void _tabletView(WidgetTester tester, Size size) {
  const top = 24.0;
  const bottom = 20.0;
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: top, bottom: bottom)
    ..viewPadding = const FakeViewPadding(top: top, bottom: bottom);
  addTearDown(tester.view.reset);
}

Future<void> _pumpFor(WidgetTester tester, Duration total) async {
  const step = Duration(milliseconds: 100);
  for (var t = Duration.zero; t < total; t += step) {
    await tester.pump(step);
  }
}
