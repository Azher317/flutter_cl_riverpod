import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

extension RefreshWhenStale on Ref {
  /// Reloads this provider when the app comes back after a long absence
  /// ([AppLifecycle.longAway], 5 min) and its load is older than [after]
  /// (default [AppLifecycle.defaultStaleAfter], 5 min). One line in the
  /// provider's build, like `ref.cancelToken()`:
  ///
  /// ```dart
  /// @riverpod
  /// Future<List<Order>> orders(Ref ref) async {
  ///   ref.refreshWhenStale(); // or (after: Duration(minutes: 30))
  ///   ...
  /// }
  /// ```
  ///
  /// The screen keeps its data while it reloads (`AppAsyncView`'s thin bar).
  void refreshWhenStale({Duration after = AppLifecycle.defaultStaleAfter}) {
    final loadedAt = clock.now();
    final off = read(appLifecycleProvider).onLongResume(() {
      if (clock.now().difference(loadedAt) >= after) invalidateSelf();
    });
    onDispose(off);
  }
}
