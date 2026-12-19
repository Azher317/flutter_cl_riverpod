// Rule: the "start offline" switch (SIMULATE_OFFLINE) is for the simulator
// only: debug builds, on env/fake.json, asked for with a --dart-define, and
// off by default (lib/core/config/debug_tools.dart). bin/build_release.sh
// refuses a release that names it.
import 'package:app/core/config/debug_tools.dart';
import 'package:app/core/network/api_document.dart';
import 'package:app/core/network/reachability.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('off by default: a run that does not ask is online', () {
    // The tests run with no --dart-define, like an ordinary run.
    expect(simulateOffline, isFalse);
    expect(Reachability.forApp().isOffline, isFalse);
  });

  group('resolveSimulateOffline', () {
    test('debug build on fake data that asks for it gets it', () {
      expect(
        resolveSimulateOffline(debug: true, fake: true, requested: true),
        isTrue,
      );
    });
    test('a release build never gets it, even when asked', () {
      expect(
        resolveSimulateOffline(debug: false, fake: true, requested: true),
        isFalse,
      );
    });
    test('a run on a real server never gets it, even when asked', () {
      expect(
        resolveSimulateOffline(debug: true, fake: false, requested: true),
        isFalse,
      );
    });
    test('the constant the app uses agrees with it', () {
      expect(
        simulateOffline,
        resolveSimulateOffline(
          debug: kDebugMode,
          fake: ApiDocument.isFake,
          requested: const bool.fromEnvironment('SIMULATE_OFFLINE'),
        ),
      );
    });
    test('a run that does not ask does not get it', () {
      expect(
        resolveSimulateOffline(debug: true, fake: true, requested: false),
        isFalse,
      );
    });
  });

  test('simulated offline stays offline whatever the requests say', () {
    final r = Reachability.simulatedOffline();
    addTearDown(r.dispose);
    r.answered();
    expect(r.isOffline, isTrue);
  });
}
