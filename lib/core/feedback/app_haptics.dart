import 'dart:async';

import 'package:app/core/utils/constants/sizes.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What a haptic means. Each kind always means the same thing, everywhere.
/// When to use which (and when not to vibrate at all): docs/guides/haptics.md.
enum HapticKind {
  /// A choice changed: tab, switch, segmented control, radio, stepper step,
  /// theme / language picked.
  selection,

  /// An important success that ends a flow: order placed, signed in,
  /// payment done.
  success,

  /// The user's own input was rejected: wrong OTP, a limit reached,
  /// a form submitted with errors.
  error,
}

/// The app's only way to play a haptic; widgets never call
/// [HapticFeedback] directly. Sparing: only a selection change, the success
/// of a main action, and the user's own input rejected. Every haptic comes
/// with something visible, and plain buttons don't vibrate (their pressed
/// state is the feedback).
///
/// - success / error are iOS's notification patterns; on Android 11+ they
///   map to `CONFIRM` / `REJECT`, and play nothing on older Android.
/// - Two switches must both be on: the phone's own (System Haptics / Touch
///   feedback) and the app's "Vibration" setting ([enabled], kept in step by
///   `settingsProvider`, default on). Reduce motion doesn't turn them off.
/// - The same kind within [Time.hapticGap] is dropped, so fast taps don't
///   stack. Fire-and-forget: never throws, never blocks.
abstract final class AppHaptics {
  static final Map<HapticKind, DateTime> _last = {};

  /// The app's "Vibration" setting. Set only by `settingsProvider`.
  static bool enabled = true;

  static void selection() => _play(HapticKind.selection);
  static void success() => _play(HapticKind.success);
  static void error() => _play(HapticKind.error);

  /// Forgets the throttle (between tests).
  @visibleForTesting
  static void reset() {
    _last.clear();
    enabled = true;
  }

  static void _play(HapticKind kind) {
    if (!enabled) return;
    final now = clock.now();
    final last = _last[kind];
    if (last != null && now.difference(last) < Time.hapticGap) return;
    _last[kind] = now;
    final Future<void> Function() call = switch (kind) {
      HapticKind.selection => HapticFeedback.selectionClick,
      HapticKind.success => HapticFeedback.successNotification,
      HapticKind.error => HapticFeedback.errorNotification,
    };
    try {
      unawaited(call().catchError((Object _) {}));
    } on Object {
      // A haptic is never worth a crash.
    }
  }
}
