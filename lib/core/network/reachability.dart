import 'dart:async';

import 'package:app/core/config/debug_tools.dart';
import 'package:app/core/network/api_document.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reachability.g.dart';

/// Whether the app can reach its server, as the app's own requests show it.
/// No connectivity package: being on Wi-Fi doesn't mean the server answers.
///
/// - A request that fails with a connection error ([connectionFailed]) means
///   offline; any answer from the server, even a 4xx ([answered]), means
///   online. `DioConsumer` reports both; nothing else does.
/// - A change shows only after it held for [settle] (1.5 s), so a single blip
///   never flashes the banner.
/// - While offline, and only while the app is in the foreground, [probe]
///   (a HEAD to the API host) runs every [probeEvery] (10 s). Never while
///   online, never in the background.
///
/// [isOffline] is what the banner, the retry policy (no NetworkFailure retry
/// while offline) and the write guard (no write sent while offline) read.
class Reachability extends ChangeNotifier {
  Reachability({required this.probe, bool startOffline = false})
    : _offline = startOffline,
      _seen = startOffline,
      _simulated = false {
    if (startOffline) _startProbing();
  }

  /// Offline for the whole run, whatever the requests say: the debug-only
  /// `SIMULATE_OFFLINE` switch (debug_tools.dart). No probe, no change.
  Reachability.simulatedOffline()
    : probe = _neverAnswers,
      _offline = true,
      _seen = true,
      _simulated = true;

  /// The app's own: the probe is a HEAD to the API host.
  factory Reachability.forApp() => simulateOffline
      ? Reachability.simulatedOffline()
      : Reachability(probe: headApiHost);

  /// How long a change must hold before it shows.
  static const settle = Duration(milliseconds: 1500);

  /// How often the server is checked while offline.
  static const probeEvery = Duration(seconds: 10);

  /// Whether the server answered a light check. Never throws.
  final Future<bool> Function() probe;

  final bool _simulated;

  /// The state shown (settled).
  bool _offline;

  /// The state the last request showed (not yet settled).
  bool _seen;
  bool _foreground = true;
  Timer? _settleTimer;
  Timer? _probeTimer;
  AppLifecycleListener? _lifecycle;

  bool get isOffline => _offline;

  /// A request reached the server (any status).
  void answered() => _see(offline: false);

  /// A request failed because the server could not be reached.
  void connectionFailed() => _see(offline: true);

  /// Pauses the probe while the app is in the background.
  set foreground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    _offline && value ? _startProbing() : _stopProbing();
  }

  /// Follows the app going to the background and back (main.dart).
  void followAppLifecycle() {
    _lifecycle ??= AppLifecycleListener(
      onStateChange: (state) => foreground = state == AppLifecycleState.resumed,
    );
  }

  void _see({required bool offline}) {
    if (_simulated) return;
    _seen = offline;
    if (_seen == _offline) {
      _settleTimer?.cancel();
      _settleTimer = null;
      return;
    }
    _settleTimer ??= Timer(settle, _settle);
  }

  void _settle() {
    _settleTimer = null;
    if (_seen == _offline) return;
    _offline = _seen;
    _offline ? _startProbing() : _stopProbing();
    notifyListeners();
  }

  void _startProbing() {
    if (_simulated || !_foreground || _probeTimer != null) return;
    _probeTimer = Timer.periodic(probeEvery, (_) => unawaited(_check()));
  }

  void _stopProbing() {
    _probeTimer?.cancel();
    _probeTimer = null;
  }

  Future<void> _check() async {
    if (await probe()) answered();
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _stopProbing();
    _lifecycle?.dispose();
    super.dispose();
  }

  static Future<bool> _neverAnswers() async => false;

  /// A HEAD to the API host's root: any answer (even a 404) means the server
  /// is reachable. A bare Dio, so no token, no logger, no reports.
  static Future<bool> headApiHost() async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
        validateStatus: (_) => true,
      ),
    );
    try {
      await dio.head<void>('${Uri.parse(ApiDocument.baseUrl).origin}/');
      return true;
    } on Object catch (_) {
      return false;
    } finally {
      dio.close(force: true);
    }
  }
}

/// The app's [Reachability]. main.dart overrides it with the one its retry
/// policy reads; tests get their own (online, never probing unless they make
/// it go offline).
// keepAlive: App-lifetime service: the connection state.
@Riverpod(keepAlive: true)
Reachability reachability(Ref ref) {
  final r = Reachability(probe: Reachability.headApiHost);
  ref.onDispose(r.dispose);
  return r;
}

/// Whether the server is unreachable (settled), for the widgets that show it.
// keepAlive: App-lifetime service: the connection state.
@Riverpod(keepAlive: true)
class IsOffline extends _$IsOffline {
  @override
  bool build() {
    final r = ref.watch(reachabilityProvider);
    void sync() => state = r.isOffline;
    r.addListener(sync);
    ref.onDispose(() => r.removeListener(sync));
    return r.isOffline;
  }
}
