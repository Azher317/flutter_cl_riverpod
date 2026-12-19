// Every screen passes the accessibility sweep and takes large text (UX step
// 9, decided 2026-12-19): Flutter's Android and iOS tap-target, labelled
// tap-target and text-contrast guidelines in Arabic and English, light and
// dark; no overflow at text scale 2.0 on every screen, and at 3.1 (iOS's
// largest accessibility size) on the main ones, login and home. A new screen
// adds itself here (add-feature skill, step 15).
import 'package:app/core/errors/retry_policy.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/theme/app_fonts.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/features/auth/di/auth_providers.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart';
import 'package:app/features/home/presentation/screens/home_screen.dart';
import 'package:app/features/splash/presentation/screens/splash_screen.dart';
import 'package:app/router/not_found_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/fakes/auth_fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/screen_checks.dart';

Future<void> _login(
  WidgetTester tester, {
  required Locale locale,
  required ThemeMode themeMode,
  required Size size,
  required double textScale,
}) async {
  final container = ProviderContainer.test(
    retry: appRetry,
    overrides: [
      authRepositoryProvider.overrideWithValue(
        FakeAuthRepository(const Right(testSession)),
      ),
      sessionRepositoryProvider.overrideWithValue(FakeSessionRepository()),
    ],
  );
  await container.read(sessionProvider.future);
  await pumpApp(
    tester,
    UncontrolledProviderScope(container: container, child: const LoginScreen()),
    locale: locale,
    themeMode: themeMode,
    size: size,
    textScale: textScale,
  );
}

Future<void> _home(
  WidgetTester tester, {
  required Locale locale,
  required ThemeMode themeMode,
  required Size size,
  required double textScale,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await pumpApp(
    tester,
    const HomeScreen(),
    locale: locale,
    themeMode: themeMode,
    size: size,
    textScale: textScale,
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  // The plant photo decodes on real time.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

Future<void> _splash(
  WidgetTester tester, {
  required Locale locale,
  required ThemeMode themeMode,
  required Size size,
  required double textScale,
}) => pumpApp(
  tester,
  const SplashScreen(),
  locale: locale,
  themeMode: themeMode,
  size: size,
  textScale: textScale,
);

Future<void> _notFound(
  WidgetTester tester, {
  required Locale locale,
  required ThemeMode themeMode,
  required Size size,
  required double textScale,
}) async {
  setWindowSize(tester, size);
  final router = GoRouter(
    initialLocation: '/nowhere',
    errorPageBuilder: notFoundPage,
    routes: [GoRoute(path: '/', builder: (_, _) => const SizedBox())],
  );
  addTearDown(router.dispose);
  final fonts = AppFontScheme.of(locale);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(fonts: fonts),
      darkTheme: AppTheme.dark(fonts: fonts),
      themeMode: themeMode,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final screens = <String, ScreenPump>{
    'login': _login,
    'home': _home,
    'splash': _splash,
    'not found': _notFound,
  };
  for (final MapEntry(key: name, value: pump) in screens.entries) {
    guidelineSweep(name, pump);
    textScaleSweep(name, pump);
  }
  textScaleSweep('login', _login, scale: 3.1);
  textScaleSweep('home', _home, scale: 3.1);
}
