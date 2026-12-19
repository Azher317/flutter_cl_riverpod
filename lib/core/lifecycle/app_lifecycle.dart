import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_lifecycle.g.dart';

/// The app going to the background and back, in one place: the app's only
/// `AppLifecycleListener` (bin/check_arch.sh). Everything else subscribes
/// here.
///
/// - [foreground] (a [ChangeNotifier]): `Reachability` probes only while it
///   is true.
/// - [onResume]: every return to the foreground.
/// - [onLongResume]: a return after [longAway] (5 min) or more in the
///   background. Stale loads refresh (`ref.refreshWhenStale`), permission
///   states are read again and the app config is checked
///   (resume_checks.dart).
/// - [nextResume]: the next return, once (back from the Settings app).
///
/// main.dart creates the app's one and calls [listen]; tests drive it with
/// [changed].
class AppLifecycle extends ChangeNotifier {
  AppLifecycle();

  /// How long in the background counts as a long absence.
  static const longAway = Duration(minutes: 5);

  /// How old a load may be before a long absence refreshes it, unless its
  /// provider says otherwise (`ref.refreshWhenStale(after: …)`).
  static const defaultStaleAfter = Duration(minutes: 5);

  AppLifecycleListener? _listener;
  bool _foreground = true;
  DateTime? _leftAt;
  final _onResume = <VoidCallback>[];
  final _onLongResume = <VoidCallback>[];

  bool get foreground => _foreground;

  /// Follows the platform's lifecycle (main.dart, once).
  void listen() {
    _listener ??= AppLifecycleListener(onStateChange: changed);
  }

  /// A lifecycle change, from the platform or a test.
  void changed(AppLifecycleState state) {
    final now = state == AppLifecycleState.resumed;
    // Leaving for the background (not a notification shade, which is only
    // `inactive`) starts the clock.
    if (!now &&
        _leftAt == null &&
        (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused)) {
      _leftAt = clock.now();
    }
    if (now == _foreground) return;
    _foreground = now;
    notifyListeners();
    if (!now) return;
    final leftAt = _leftAt;
    _leftAt = null;
    final away = leftAt == null
        ? Duration.zero
        : clock.now().difference(leftAt);
    for (final f in List.of(_onResume)) {
      f();
    }
    if (away >= longAway) {
      for (final f in List.of(_onLongResume)) {
        f();
      }
    }
  }

  /// Calls [f] on every return to the foreground. Returns the unsubscribe.
  VoidCallback onResume(VoidCallback f) {
    _onResume.add(f);
    return () => _onResume.remove(f);
  }

  /// Calls [f] on a return after [longAway] or more. Returns the
  /// unsubscribe.
  VoidCallback onLongResume(VoidCallback f) {
    _onLongResume.add(f);
    return () => _onLongResume.remove(f);
  }

  /// Completes on the next return to the foreground.
  Future<void> nextResume() {
    final done = Completer<void>();
    late final VoidCallback off;
    off = onResume(() {
      off();
      if (!done.isCompleted) done.complete();
    });
    return done.future;
  }

  @override
  void dispose() {
    _listener?.dispose();
    _onResume.clear();
    _onLongResume.clear();
    super.dispose();
  }
}

/// The app's [AppLifecycle]. main.dart overrides it with one that follows the
/// platform; tests get one they drive with [AppLifecycle.changed].
// keepAlive: App-lifetime service: the app lifecycle.
@Riverpod(keepAlive: true)
AppLifecycle appLifecycle(Ref ref) {
  final lifecycle = AppLifecycle();
  ref.onDispose(lifecycle.dispose);
  return lifecycle;
}
