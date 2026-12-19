// Rule: the app is offline when its requests fail with connection errors and
// online again when one is answered; a change shows only after it held 1.5 s,
// so a single blip never flashes the banner; while offline (and only then,
// and only in the foreground) the API host is checked every 10 s
// (lib/core/network/reachability.dart).
import 'package:app/core/network/reachability.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int probes;
  late bool serverAnswers;
  late int changes;

  Reachability make({bool startOffline = false}) {
    probes = 0;
    serverAnswers = false;
    changes = 0;
    final r = Reachability(
      startOffline: startOffline,
      probe: () async {
        probes++;
        return serverAnswers;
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
}
