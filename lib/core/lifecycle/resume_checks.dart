import 'package:app/core/config/app_config_check.dart';
import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/permissions/permission_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'resume_checks.g.dart';

/// What the app checks again when it comes back after a long absence
/// ([AppLifecycle.longAway], 5 min). Loads refresh themselves
/// (`ref.refreshWhenStale`); this does the app-wide part:
///
/// - permission states are read again (`permissionStatusProvider`): the user
///   may have changed them in the Settings app meanwhile;
/// - the app config is checked again ([AppConfigCheck]; a no-op until an
///   app adds one).
///
/// Started once by app.dart.
// keepAlive: App-lifetime service: the app lifecycle.
@Riverpod(keepAlive: true)
void resumeChecks(Ref ref) {
  final off = ref.watch(appLifecycleProvider).onLongResume(() {
    ref.invalidate(permissionStatusProvider);
    ref.read(appConfigCheckProvider).check().catchError((
      Object e,
      StackTrace s,
    ) {
      AppLogger.handle(e, s, 'Resume: app config not checked');
    });
  });
  ref.onDispose(off);
}
