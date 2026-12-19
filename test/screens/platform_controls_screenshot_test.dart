@Tags(['screenshot'])
library;

import 'package:app/core/widgets/form_fields/adaptive_pickers.dart';
import 'package:app/core/widgets/overlay/app_dialog.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart'; // new_app:sign-in
import 'package:app/features/home/presentation/screens/home_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_screen.dart';

/// The platform's own controls inside the shared widgets (UX step 9): the
/// same screens on iPhone, next to the Android renders, to
/// `build/screens/<screen>-ios-<lang|theme>.png`; and the confirm alert and
/// date picker on both platforms, to
/// `build/screens/shared-<control>-<platform>-<theme>.png`. Run:
/// `flutter test --tags screenshot --run-skipped test/screens/platform_controls_screenshot_test.dart`
void main() {
  setUpAll(loadScreenFonts);

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  for (final lang in ['ar', 'en']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('home on iPhone, $lang, ${mode.name}', (tester) async {
        final file = await renderScreen(
          tester,
          screen: 'home-ios',
          state: '$lang-${mode.name}',
          child: const HomeScreen(),
          locale: Locale(lang),
          themeMode: mode,
        );
        expect(file.existsSync(), isTrue);
      }, variant: ios);
    }
  }

  // new_app:sign-in-start
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('login on iPhone, ${mode.name}', (tester) async {
      final file = await renderScreen(
        tester,
        screen: 'shared-login-ios',
        state: mode.name,
        child: const LoginScreen(),
        themeMode: mode,
        wait: const Duration(milliseconds: 500),
      );
      expect(file.existsSync(), isTrue);
    }, variant: ios);
  }
  // new_app:sign-in-end

  final controls = <String, void Function(BuildContext)>{
    'confirm': (context) => showConfirmDialog(
      context,
      title: 'Delete photo?',
      message: 'It is removed from every album.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      destructive: true,
    ),
    'date': (context) => showAppDatePicker(
      context,
      initial: DateTime(2026, 12, 19),
      first: DateTime(2020),
      last: DateTime(2030),
    ),
  };
  for (final MapEntry(key: name, value: open) in controls.entries) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        '$name, ${mode.name}',
        (tester) async {
          final platform = defaultTargetPlatform.name.toLowerCase();
          var opened = false;
          final file = await renderScreen(
            tester,
            screen: 'shared-$name',
            state: '$platform-${mode.name}',
            locale: const Locale('en'),
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  if (!opened) {
                    opened = true;
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => open(context),
                    );
                  }
                  return const SizedBox.expand();
                },
              ),
            ),
            themeMode: mode,
            wait: const Duration(milliseconds: 800),
          );
          expect(file.existsSync(), isTrue);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.iOS,
          TargetPlatform.android,
        }),
      );
    }
  }
}
