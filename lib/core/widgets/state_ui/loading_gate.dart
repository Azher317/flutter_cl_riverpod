import 'dart:async';

import 'package:app/core/utils/constants/sizes.dart';
import 'package:flutter/foundation.dart';

/// Decides when a loading look is on screen, so it never flashes:
///
/// - busy for less than [Time.loadingDelay] (300 ms): nothing is shown;
/// - once [visible], it stays at least [Time.loadingMinimum] (500 ms), even if
///   the work ends sooner;
/// - busy for [Time.loadingSlow] (5 s): [slow] turns on.
///
/// Used by `AppAsyncView` (skeleton, reload bar) and `FilledLoadingButton`
/// (spinner). Tell it with [busy]; it notifies only from its timers, so
/// [busy] can be set from `initState` / `didUpdateWidget` and read in
/// `build` right after.
class LoadingGate extends ChangeNotifier {
  bool _busy = false;
  bool _visible = false;
  bool _held = false;
  bool _slow = false;
  Timer? _delay;
  Timer? _hold;
  Timer? _slowTimer;

  /// Whether the loading look is drawn now.
  bool get visible => _visible;

  /// Whether the work has run past [Time.loadingSlow].
  bool get slow => _slow;

  /// Whether the work is still running (as last told).
  bool get isBusy => _busy;

  set busy(bool value) {
    if (value == _busy) return;
    _busy = value;
    if (value) {
      _slowTimer = Timer(Time.loadingSlow, () {
        _slow = true;
        notifyListeners();
      });
      // Already drawn and held from the last run: it just stays.
      if (!_visible) _delay = Timer(Time.loadingDelay, _show);
    } else {
      _delay?.cancel();
      _slowTimer?.cancel();
      _slow = false;
      if (_visible && !_held) _visible = false;
    }
  }

  void _show() {
    _visible = true;
    _held = true;
    _hold = Timer(Time.loadingMinimum, () {
      _held = false;
      if (!_busy && _visible) {
        _visible = false;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _delay?.cancel();
    _hold?.cancel();
    _slowTimer?.cancel();
    super.dispose();
  }
}
