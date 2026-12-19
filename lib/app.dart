import 'dart:async';

import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:app/core/lifecycle/resume_checks.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/network/reachability.dart';
import 'package:app/core/push/push_host.dart';
import 'package:app/core/settings/app_settings_provider.dart';
import 'package:app/core/theme/app_fonts.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/theme/theme_change.dart';
import 'package:app/core/theme/theme_reveal.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/animation/reduce_motion_scope.dart';
import 'package:app/core/widgets/branding/splash_host.dart';
import 'package:app/core/widgets/state_ui/offline_banner.dart';
import 'package:app/main.dart';
import 'package:app/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(settingsProvider.select((s) => s.themeMode));
    final localeCode = ref.watch(settingsProvider.select((s) => s.locale));
    final router = ref.watch(routerProvider);
    // After 5+ minutes away: permissions read again, config checked
    // (resume_checks.dart).
    ref.watch(resumeChecksProvider);

    // Font families follow the active script, so changing the language swaps
    // the typography along with the strings.
    final fonts = AppFontScheme.of(localeCode);

    // iOS Reduce Motion counts as "reduce motion" everywhere below, toggled
    // live (see ReduceMotionScope).
    return ReduceMotionScope(
      child: Builder(
        builder: (context) => MaterialApp.router(
          title: appName,
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          // State restoration: Android process death returns to the same
          // location (the router) and pages (`appPage` restoration ids);
          // forms that keep a draft refill themselves (FormDraftScope).
          restorationScopeId: 'app',
          scaffoldMessengerKey: AppMessenger.key,
          // Locale: the one chosen in settings, else the phone's language
          // when the app ships it, else AppConfig.defaultLanguage.
          locale: localeCode,
          localeListResolutionCallback: resolveAppLocale,
          onGenerateTitle: (context) => context.l10n.appName,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // Theme
          themeMode: themeMode,
          darkTheme: AppTheme.dark(fonts: fonts),
          theme: AppTheme.light(fonts: fonts),
          // Light ⇄ dark and language changes: a circle from the tap
          // (ThemeRevealHost), else a soft fade (ThemeX.changeAnimation).
          themeAnimationStyle: ThemeX.changeAnimation(
            context,
            revealing: ref.watch(themeRevealActiveProvider),
          ),
          // ThemeRevealHost wraps routes, sheets and dialogs alike; the
          // status-bar icons follow the active theme on every screen.
          // SplashHost draws the splash over everything until it has
          // handed over to the first screen.
          builder: (context, child) => SplashHost(
            routeChanges: router.routerDelegate,
            location: () => router.routerDelegate.currentConfiguration.uri.path,
            // Push: token sync with the session and taps opened through the
            // router (does nothing until an app plugs in a provider).
            child: PushHost(
              routeChanges: router.routerDelegate,
              location: () =>
                  router.routerDelegate.currentConfiguration.uri.path,
              open: (route) => unawaited(router.push(route)),
              child: ThemeRevealHost(
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: Theme.of(context).brightness == Brightness.dark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark,
                  // "No internet connection" over every route, once
                  // (offline_banner.dart).
                  // "Can't reach the server" when only our server is down.
                  child: Consumer(
                    builder: (context, ref, _) {
                      final status = ref.watch(connectionProvider);
                      return OfflineBanner(
                        offline: status != ConnectionStatus.online,
                        serverDown: status == ConnectionStatus.serverDown,
                        onRecheck: ref.read(reachabilityProvider).recheck,
                        child: child ?? const SizedBox.shrink(),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
