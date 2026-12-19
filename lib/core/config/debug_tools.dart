import 'package:app/core/network/api_document.dart';
import 'package:flutter/foundation.dart';

/// Developer tools (console logs, the Dio and route loggers) are on in debug
/// builds and in any build that talks to a non-production server.
///
/// A compile-time constant: a prod release build drops everything it guards.
const bool showDebugTools = kDebugMode || ApiDocument.env != 'prod';

/// Print the request and response body of every HTTP call, not only of the
/// failed ones: `--dart-define=LOG_BODIES=true`. Use it when an endpoint
/// returns 200 with the wrong data. Has no effect without [showDebugTools].
const bool logAllBodies = bool.fromEnvironment('LOG_BODIES');

/// The route a debug build opens after the splash or sign-in instead of the
/// home route: `--dart-define=INITIAL_ROUTE=/some/path`. Used by the UI check
/// to reach a screen without tapping. Sign-in rules and redirects still apply.
/// `null` in release builds and when the value is empty or not a path.
String? resolveStartRoute({required bool debug, required String raw}) =>
    debug && raw.startsWith('/') ? raw : null;

/// Whether the app starts with Marionette, which lets the simulator check
/// (the `marionette` CLI) list the screen as text, tap, type and read logs:
/// `--dart-define=ENABLE_MARIONETTE=true`. Debug builds only.
bool resolveMarionette({required bool debug, required bool requested}) =>
    debug && requested;

/// A compile-time constant, so a release build drops Marionette entirely
/// (checked by building one and searching its binary, see the PR that added
/// it). Keep it `const`, and keep its logic the same as [resolveMarionette].
const bool marionetteEnabled =
    kDebugMode && bool.fromEnvironment('ENABLE_MARIONETTE');

final String? debugStartRoute = resolveStartRoute(
  debug: kDebugMode,
  raw: const String.fromEnvironment('INITIAL_ROUTE'),
);

/// Whether the app runs as if the server could not be reached, to show the
/// offline banner and the refused writes on a simulator:
/// `--dart-define=SIMULATE_OFFLINE=true`, together with env/fake.json
/// (docs/guides/building.md "Run with no backend"). Only in debug builds on
/// fake data; there is no setting for it in the app, and
/// bin/build_release.sh refuses a build that names it.
bool resolveSimulateOffline({
  required bool debug,
  required bool fake,
  required bool requested,
}) => debug && fake && requested;

/// A compile-time constant, so a release build drops it. Keep its logic the
/// same as [resolveSimulateOffline].
const bool simulateOffline =
    kDebugMode &&
    ApiDocument.isFake &&
    bool.fromEnvironment('SIMULATE_OFFLINE');
