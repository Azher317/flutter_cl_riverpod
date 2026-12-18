@Tags(['screenshot'])
library;

import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/features/auth/di/auth_providers.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/auth/fakes/auth_fakes.dart';
import '../helpers/render_screen.dart';

/// Renders the login screen to build/screens/login-*.png, in the default
/// language (light and dark) and in English. Run:
/// `flutter test --tags screenshot --run-skipped test/screens/login_screenshot_test.dart`
void main() {
  setUpAll(loadScreenFonts);

  final overrides = [
    authRepositoryProvider.overrideWithValue(
      FakeAuthRepository(const Right(testSession)),
    ),
    sessionRepositoryProvider.overrideWithValue(FakeSessionRepository()),
  ];

  testWidgets('login, default language, light', (tester) async {
    final file = await renderScreen(
      tester,
      screen: 'login',
      state: 'data',
      child: const LoginScreen(),
      overrides: overrides,
    );
    expect(file.existsSync(), isTrue);
  });

  testWidgets('login, default language, dark', (tester) async {
    final file = await renderScreen(
      tester,
      screen: 'login',
      state: 'data-dark',
      child: const LoginScreen(),
      overrides: overrides,
      themeMode: ThemeMode.dark,
    );
    expect(file.existsSync(), isTrue);
  });

  testWidgets('login, English', (tester) async {
    final file = await renderScreen(
      tester,
      screen: 'login',
      state: 'data-en',
      child: const LoginScreen(),
      overrides: overrides,
      locale: const Locale('en'),
    );
    expect(file.existsSync(), isTrue);
  });
}
