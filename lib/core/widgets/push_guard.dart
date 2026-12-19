import 'package:app/core/utils/constants/sizes.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One push per tap: a second tap while the first one's page is still on
/// its way is ignored, so a quick double tap never opens a screen twice.
///
/// [AppListTile] uses it for every tap. A custom tappable that opens a
/// screen wraps its handler the same way:
///
/// ```dart
/// onTap: () => PushGuard.run(context, () => context.push(RouteNames.order)),
/// ```
///
/// After a guarded tap, the next one is ignored until the screen it was
/// made on is no longer the top route (the new page landed; a redirect may
/// take a while), or [Time.pushGuard] passed (the tap opened nothing). A tap
/// on a screen that is not the top route (another page is sliding in over
/// it) is ignored too.
abstract final class PushGuard {
  static bool _busy = false;

  /// Runs [action] unless a push started by an earlier tap is in progress.
  static void run(BuildContext context, VoidCallback action) {
    final route = ModalRoute.of(context);
    if (_busy || (route != null && !route.isCurrent)) return;
    _busy = true;
    action();
    final scheduler = SchedulerBinding.instance;
    // The time of the last frame drawn before the tap.
    final start = scheduler.currentSystemFrameTimeStamp;
    void check(Duration _) {
      final waited = scheduler.currentSystemFrameTimeStamp - start;
      final landed = route == null || !route.isActive || !route.isCurrent;
      if (landed || waited >= Time.pushGuard) {
        _busy = false;
      } else {
        scheduler.scheduleFrameCallback(check);
      }
    }

    scheduler.scheduleFrameCallback(check);
  }
}
