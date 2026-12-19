import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_config_check.g.dart';

/// Checks the app's remote config (minimum version, maintenance, feature
/// switches) again. Run on a return after a long absence
/// (resume_checks.dart). The structure ships [NoAppConfigCheck]; the app
/// config step adds the real one and overrides [appConfigCheckProvider].
abstract interface class AppConfigCheck {
  Future<void> check();
}

class NoAppConfigCheck implements AppConfigCheck {
  const NoAppConfigCheck();

  @override
  Future<void> check() async {}
}

// keepAlive: App-lifetime service: the app config.
@Riverpod(keepAlive: true)
AppConfigCheck appConfigCheck(Ref ref) => const NoAppConfigCheck();
