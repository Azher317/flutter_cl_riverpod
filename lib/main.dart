import 'dart:async';

import 'package:app/app.dart';
import 'package:app/core/config/debug_tools.dart';
import 'package:app/core/config/marionette_setup.dart';
import 'package:app/core/errors/retry_policy.dart';
import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:app/core/network/api_document.dart';
import 'package:app/core/network/reachability.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/storage/fresh_install_guard.dart';
import 'package:app/core/storage/secure_storage_provider.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timeago/timeago.dart' as timeago;

const String appName = 'Starter';

Future<void> main() async {
  // Every run names its server (env/*.json); stop here if this one didn't.
  ApiDocument.assertConfigured();

  // Marionette lets the simulator check (build-phase, the `marionette` CLI)
  // list the screen as text, tap, type with the real keyboard open, switch
  // dark mode and text size, and read the app's log lines. Debug builds that
  // ask for it only (--dart-define=ENABLE_MARIONETTE=true); `marionetteEnabled`
  // is a constant, so a release build contains none of it.
  final marionetteLogs = marionetteEnabled ? PrintLogCollector() : null;
  await runZonedGuarded(
    () async {
      final binding = marionetteEnabled
          ? MarionetteBinding.ensureInitialized(
              marionetteConfiguration(marionetteLogs!),
            )
          : WidgetsFlutterBinding.ensureInitialized();
      // Hold the native splash until SplashHost's first frame matches it
      // (SplashHost removes it).
      FlutterNativeSplash.preserve(widgetsBinding: binding);

      FlutterError.onError = (details) {
        // Debug: Flutter prints it in its own format (widget path, links),
        // so AppLogger doesn't print it a second time; it still reaches the
        // ErrorReporter.
        if (kDebugMode) FlutterError.presentError(details);
        AppLogger.fatal(
          details.exception,
          details.stack,
          'FlutterError',
          printedByFlutter: kDebugMode,
        );
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        AppLogger.fatal(error, stack, 'Uncaught platform error');
        return true;
      };

      // Startup work that doesn't depend on each other runs together, so the
      // first frame waits for the slowest step, not the sum of all of them:
      //   final (prefs, _) = await (SharedPreferences.getInstance(),
      //       Firebase.initializeApp()).wait;
      // Keep only ordered steps sequential (e.g. a storage wipe before reads).
      final sharedPreferences = await SharedPreferences.getInstance();
      // Ordered: a reinstall must wipe the Keychain before the session is
      // restored from it.
      await FreshInstallGuard.run(sharedPreferences, createSecureStorage());

      timeago.setLocaleMessages(
        'ar',
        timeago.ArMessages(),
      ); // Arabic time labels

      // The app's one lifecycle listener (app_lifecycle.dart): background
      // and back, long absences.
      final lifecycle = AppLifecycle()..listen();

      // Offline or online, as the app's own requests show it. The retry
      // policy reads the same one the app shows (reachability.dart). It
      // probes only in the foreground.
      final reachability = Reachability.forApp();
      lifecycle.addListener(
        () => reachability.foreground = lifecycle.foreground,
      );

      runApp(
        ProviderScope(
          // One retry policy for every provider whose load fails
          // (retry_policy.dart): only transient failures, 3 times, quickly;
          // no NetworkFailure retry while offline.
          retry: (count, error) =>
              appRetry(count, error, offline: reachability.isOffline),
          overrides: [
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            reachabilityProvider.overrideWithValue(reachability),
            appLifecycleProvider.overrideWithValue(lifecycle),
          ],
          // Marionette's dark-mode and text-size switches (set-device-config).
          child: marionetteEnabled
              ? const MarionetteDeviceConfig(child: App())
              : const App(),
        ),
      );
    },
    (error, stack) {
      AppLogger.fatal(error, stack, 'Uncaught async error');
    },
    // Every printed line (AppLogger, Flutter's error reports) also goes to
    // `marionette get-logs`.
    zoneSpecification: marionetteLogs == null
        ? null
        : ZoneSpecification(
            print: (self, parent, zone, line) {
              parent.print(zone, line);
              marionetteLogs.addLog(line);
            },
          ),
  );
}
