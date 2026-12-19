// Rule: the app is offline when its requests fail with connection errors and
// online again when one is answered; a change shows only after it held 1.5 s,
// so a single blip never flashes the banner; while offline (and only then,
// and only in the foreground) the API host is checked every 10 s
// (lib/core/network/reachability.dart). A recheck (a write about to be
// refused, Retry) probes once at once, shared by callers, and a server that
// answers turns the app online with no settle; a failed probe asks a public
// host whether only our server is down.
import 'dart:async';

import 'package:app/core/network/reachability.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int probes;
  late bool serverAnswers;
  late int changes;
  late int internetChecks;
  late bool internetAnswers;

  /// When set, each probe waits for it (a slow server).
  Completer<bool>? slowProbe;

  Reachability make({bool startOffline = false}) {
    probes = 0;
    serverAnswers = false;
    changes = 0;
    internetChecks = 0;
    internetAnswers = false;
    slowProbe = null;
    final r = Reachability(
      startOffline: startOffline,
      probe: () async {
        probes++;
        return slowProbe?.future ?? serverAnswers;
      },
      internet: () async {
        internetChecks++;
        return internetAnswers;
      },
    )..addListener(() => changes++);
    addTearDown(r.dispose);
    return r;
  }

  Future<void> wait(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  testWidgets('a blip under 1.5 s shows nothing', (tester) async {
    final r = make();
    r.connectionFailed();
    await wait(tester, 1400);
    r.answered();
    await wait(tester, 5000);

    expect(r.isOffline, isFalse);
    expect(changes, 0);
  });

  testWidgets('a connection error that holds 1.5 s turns offline; an answer '
      'that holds 1.5 s turns online', (tester) async {
    final r = make();
    r.connectionFailed();
    await wait(tester, 1499);
    expect(r.isOffline, isFalse);
    await wait(tester, 1);
    expect(r.isOffline, isTrue);
    expect(changes, 1);

    r.answered();
    await wait(tester, 1499);
    expect(r.isOffline, isTrue);
    await wait(tester, 1);
    expect(r.isOffline, isFalse);
    expect(changes, 2);
  });

  testWidgets('an answer under 1.5 s while offline keeps the banner', (
    tester,
  ) async {
    final r = make(startOffline: true);
    r.answered();
    await wait(tester, 1000);
    r.connectionFailed();
    await wait(tester, 3000);
    expect(r.isOffline, isTrue);
    expect(changes, 0);
  });

  testWidgets('never checks the server while online', (tester) async {
    final r = make();
    await wait(tester, 60000);
    expect(probes, 0);
    expect(r.isOffline, isFalse);
  });

  testWidgets('while offline, checks every 10 s; online again when the server '
      'answers, and then stops checking', (tester) async {
    final r = make(startOffline: true);
    await wait(tester, 9999);
    expect(probes, 0);
    await wait(tester, 1);
    expect(probes, 1);
    await wait(tester, 10000);
    expect(probes, 2);
    expect(r.isOffline, isTrue);

    serverAnswers = true;
    await wait(tester, 10000);
    expect(probes, 3);
    await wait(tester, 1500);
    expect(r.isOffline, isFalse);

    await wait(tester, 60000);
    expect(probes, 3);
  });

  testWidgets('going offline after a lost connection starts the 10 s check', (
    tester,
  ) async {
    final r = make();
    r.connectionFailed();
    await wait(tester, 1500);
    expect(r.isOffline, isTrue);
    await wait(tester, 10000);
    expect(probes, 1);
  });

  testWidgets('no check while the app is in the background', (tester) async {
    final r = make(startOffline: true);
    r.foreground = false;
    await wait(tester, 60000);
    expect(probes, 0);

    r.foreground = true;
    await wait(tester, 10000);
    expect(probes, 1);
  });

  group('recheck', () {
    testWidgets('the server answers: online at once, no settle, no 10 s '
        'wait, and the 10 s check stops', (tester) async {
      final r = make(startOffline: true);
      serverAnswers = true;
      expect(await r.recheck(), isTrue);
      expect(r.isOffline, isFalse);
      expect(probes, 1);
      expect(changes, 1);

      await wait(tester, 60000);
      expect(probes, 1);
    });

    testWidgets('the server still down: stays offline, one probe', (
      tester,
    ) async {
      final r = make(startOffline: true);
      expect(await r.recheck(), isFalse);
      expect(r.isOffline, isTrue);
      expect(probes, 1);
    });

    testWidgets('two callers at once share one probe', (tester) async {
      final r = make(startOffline: true);
      slowProbe = Completer<bool>();
      final a = r.recheck();
      final b = r.recheck();
      slowProbe!.complete(true);
      expect(await Future.wait([a, b]), [true, true]);
      expect(probes, 1);
    });

    testWidgets('a server that never answers counts as down after 3 s', (
      tester,
    ) async {
      final r = make(startOffline: true);
      slowProbe = Completer<bool>();
      bool? result;
      unawaited(r.recheck().then((v) => result = v));
      await wait(tester, 2999);
      expect(result, isNull);
      await wait(tester, 1);
      expect(result, isFalse);
      expect(r.isOffline, isTrue);
    });

    testWidgets('while online it checks nothing', (tester) async {
      final r = make();
      expect(await r.recheck(), isTrue);
      expect(probes, 0);
    });
  });

  group('server down or no internet', () {
    testWidgets('a failed probe while the internet answers: only the server '
        'is down', (tester) async {
      final r = make(startOffline: true);
      internetAnswers = true;
      await r.recheck();
      expect(internetChecks, 1);
      expect(r.serverDown, isTrue);
      expect(changes, 1);
    });

    testWidgets('a failed probe with no internet either: no internet', (
      tester,
    ) async {
      final r = make(startOffline: true);
      await r.recheck();
      expect(internetChecks, 1);
      expect(r.serverDown, isFalse);
    });

    testWidgets('the 10 s check asks the internet too when the server is '
        'down', (tester) async {
      final r = make(startOffline: true);
      internetAnswers = true;
      await wait(tester, 10000);
      expect(probes, 1);
      expect(internetChecks, 1);
      expect(r.serverDown, isTrue);
    });

    testWidgets('never asks the internet while online or when the server '
        'answers', (tester) async {
      final r = make();
      await wait(tester, 60000);
      expect(internetChecks, 0);

      r.connectionFailed();
      await wait(tester, 1500);
      serverAnswers = true;
      await r.recheck();
      expect(internetChecks, 0);
      expect(r.serverDown, isFalse);
    });

    testWidgets('back online forgets that the server was down', (
      tester,
    ) async {
      final r = make(startOffline: true);
      internetAnswers = true;
      await r.recheck();
      expect(r.serverDown, isTrue);
      r.answered();
      await wait(tester, 1500);
      expect(r.isOffline, isFalse);
      expect(r.serverDown, isFalse);
    });
  });
}
