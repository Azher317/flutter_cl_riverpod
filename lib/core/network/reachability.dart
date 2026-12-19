import 'dart:async';

import 'package:app/core/config/debug_tools.dart';
import 'package:app/core/network/api_document.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
/// - [recheck] probes once, right now (a write about to be refused, Retry on
///   a no-connection error): at most one in flight, shared by every caller,
///   [recheckTimeout] (3 s). A server that answers turns the app online at
///   once, with no settle.
/// - Each failed probe is followed by one light check of the internet itself
///   ([internet], a public host): when it answers, the phone is online and
///   only our server is down ([serverDown]), so the banner and the
///   no-connection message say so. Only while offline, never in the
///   background.
///
/// [isOffline] is what the banner, the retry policy (no NetworkFailure retry
/// while offline) and the write guard (no write sent while offline) read.
class Reachability extends ChangeNotifier {
  Reachability({
    required this.probe,
    this.internet = _neverAnswers,
    bool startOffline = false,
  }) : _offline = startOffline,
       _seen = startOffline,
       _simulated = false {
    if (startOffline) _startProbing();
  }

  /// Offline for the whole run, whatever the requests say: the debug-only
  /// `SIMULATE_OFFLINE` switch (debug_tools.dart). No probe, no change.
  Reachability.simulatedOffline()
    : probe = _neverAnswers,
      internet = _neverAnswers,
      _offline = true,
      _seen = true,
      _simulated = true;

  /// The app's own: the probe is a HEAD to the API host.
  factory Reachability.forApp() => simulateOffline
      ? Reachability.simulatedOffline()
      : Reachability(probe: headApiHost, internet: pingPublicHost);

  /// How long a change must hold before it shows.
  static const settle = Duration(milliseconds: 1500);

  /// How often the server is checked while offline.
  static const probeEvery = Duration(seconds: 10);

  /// The longest [recheck] waits for the server.
  static const recheckTimeout = Duration(seconds: 3);

  /// Whether the server answered a light check. Never throws.
  final Future<bool> Function() probe;

  /// Whether the internet answered (a public host). Never throws.
  final Future<bool> Function() internet;

  final bool _simulated;

  /// The state shown (settled).
  bool _offline;

  /// The state the last request showed (not yet settled).
  bool _seen;
  bool _foreground = true;
  Timer? _settleTimer;
  Timer? _probeTimer;
  Future<bool>? _recheck;
  bool _serverDown = false;

  bool get isOffline => _offline;

  /// Offline, but the internet answers: only our server can't be reached.
  /// `false` while online, and while it isn't known.
  bool get serverDown => _offline && _serverDown;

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

  /// Checks the server now, once: `true` when it answered (the app is then
  /// online at once, no settle). Callers at the same time share one probe.
  /// While online it checks nothing and returns `true`.
  Future<bool> recheck() {
    if (!_offline || _simulated) return Future.value(!_offline);
    return _recheck ??= _recheckOnce().whenComplete(() => _recheck = null);
  }

  Future<bool> _recheckOnce() async {
    final answered = await probe().timeout(
      recheckTimeout,
      onTimeout: () => false,
    );
    if (answered) {
      _goOnlineNow();
    } else {
      await _checkInternet();
    }
    return answered;
  }

  void _goOnlineNow() {
    _settleTimer?.cancel();
    _settleTimer = null;
    _seen = false;
    if (!_offline) return;
    _offline = false;
    _serverDown = false;
    _stopProbing();
    notifyListeners();
  }

  /// After a failed probe: does the internet itself answer?
  Future<void> _checkInternet() async {
    if (!_offline || !_foreground) return;
    final up = await internet().timeout(recheckTimeout, onTimeout: () => false);
    if (!_offline || up == _serverDown) return;
    _serverDown = up;
    notifyListeners();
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
    _serverDown = false;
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
    if (await probe()) {
      answered();
    } else {
      await _checkInternet();
    }
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _stopProbing();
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

  /// The public host phones use for the same question
  /// (`connectivitycheck.gstatic.com/generate_204`): a 204 means the
  /// internet works. [recheckTimeout] at most. A bare Dio, as above.
  static Future<bool> pingPublicHost() async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: recheckTimeout,
        receiveTimeout: recheckTimeout,
        validateStatus: (_) => true,
      ),
    );
    try {
      final response = await dio.get<void>(
        'https://connectivitycheck.gstatic.com/generate_204',
      );
      return response.statusCode == 204;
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
  final r = Reachability(
    probe: Reachability.headApiHost,
    internet: Reachability.pingPublicHost,
  );
  ref.onDispose(r.dispose);
  return r;
}

/// What the app knows about its connection, for the widgets that show it.
enum ConnectionStatus {
  online,

  /// Neither our server nor the internet answers (or not known yet).
  noInternet,

  /// The internet answers; our server doesn't.
  serverDown,
}

/// The settled [ConnectionStatus].
// keepAlive: App-lifetime service: the connection state.
@Riverpod(keepAlive: true)
class Connection extends _$Connection {
  @override
  ConnectionStatus build() {
    final r = ref.watch(reachabilityProvider);
    ConnectionStatus read() => !r.isOffline
        ? ConnectionStatus.online
        : r.serverDown
        ? ConnectionStatus.serverDown
        : ConnectionStatus.noInternet;
    void sync() => state = read();
    r.addListener(sync);
    ref.onDispose(() => r.removeListener(sync));
    return read();
  }
}

/// Whether the server is unreachable (settled), for the widgets that show it.
// keepAlive: App-lifetime service: the connection state.
@Riverpod(keepAlive: true)
bool isOffline(Ref ref) =>
    ref.watch(connectionProvider) != ConnectionStatus.online;
