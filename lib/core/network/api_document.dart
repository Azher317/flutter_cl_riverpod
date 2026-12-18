import 'package:flutter/foundation.dart';

/// Where the backend lives. Every run and every build names its server with
/// one of the files in `env/`:
///
/// ```bash
/// flutter run --dart-define-from-file=env/uat.json
/// bin/build_release.sh prod appbundle   # wraps --dart-define-from-file=env/prod.json
/// ```
///
/// There is no default on purpose: a build that names no server stops at
/// launch ([assertConfigured]) instead of quietly talking to a test server.
///
/// `env/fake.json` names no server: the app runs on fake data, sign-in
/// included ([isFake]). Debug builds only; a profile or release build with it
/// stops at launch.
abstract class ApiDocument {
  const ApiDocument._();

  /// `dev`, `uat`, `prod` or `fake`. Empty when no env file was passed.
  static const String env = String.fromEnvironment('API_ENV');

  /// This run has no server: sign-in and the features still on fake data
  /// answer from the app itself (`--dart-define-from-file=env/fake.json`,
  /// docs/guides/building.md "Run with no backend"). Always false outside
  /// debug builds, so a release can never be fake.
  static const bool isFake = kDebugMode && env == 'fake';

  /// Scheme + host, no trailing slash, e.g. `https://api.example.com`.
  static const String host = String.fromEnvironment('API_HOST');

  /// Every endpoint in `Endpoints` is appended to this.
  static const String baseUrl = '$host/api/user';

  /// Relative media paths from the API are resolved against this.
  static const String mediaUrl = '$host/';

  static const _envs = {'dev', 'uat', 'prod'};

  /// Stops the app at launch, in every build mode, when the build named no
  /// server, a server that is still a placeholder, or a host that ends with
  /// `/`. Called first in `main`.
  static void assertConfigured() =>
      check(env: env, host: host, debug: kDebugMode);

  /// The rules behind [assertConfigured], taking the values as arguments so a
  /// test can try each case (the real ones are fixed at compile time).
  @visibleForTesting
  static void check({
    required String env,
    required String host,
    bool debug = false,
  }) {
    if (env == 'fake') {
      if (debug) return;
      throw StateError(
        'env/fake.json (no server, fake data) runs only in debug builds: '
        'flutter run, never --profile or --release.',
      );
    }
    if (!_envs.contains(env)) {
      throw StateError(
        'No server chosen. Run or build with '
        '--dart-define-from-file=env/<dev|uat|prod>.json, or env/fake.json '
        'to run with no server '
        '(API_ENV was "$env").',
      );
    }
    final uri = Uri.tryParse(host);
    if (uri == null || !uri.hasScheme || host.endsWith('.invalid')) {
      throw StateError(
        'API_ENV=$env but API_HOST is not set: fill env/$env.json '
        '(API_HOST was "$host").',
      );
    }
    if (host.endsWith('/')) {
      throw StateError(
        'API_HOST in env/$env.json ends with "/", which doubles the slash in '
        'every request (\$host/api/user). Remove the trailing slash '
        '(API_HOST was "$host").',
      );
    }
  }

  static String? resolveMediaPath(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final t = path.trim();
    if (t.startsWith('http://') || t.startsWith('https://')) return t;
    final base = Uri.parse(mediaUrl);
    final relative = t.startsWith('/') ? t.substring(1) : t;
    if (relative.isEmpty) return null;
    return base.resolve(relative).toString();
  }
}
