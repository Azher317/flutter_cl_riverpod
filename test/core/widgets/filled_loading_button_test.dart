// FilledLoadingButton follows the loading timing (UX step 3): taps are
// ignored at once while busy, the spinner appears only after 300 ms and,
// once shown, stays at least 500 ms; the button keeps its look meanwhile.
import 'package:app/core/widgets/buttons/filled_loading_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _ms = Duration(milliseconds: 1);

class _Harness {
  _Harness(this.tester);

  final WidgetTester tester;
  int taps = 0;
  bool _loading = false;
  late StateSetter _set;

  Future<void> pump() => pumpApp(
    tester,
    Center(
      child: StatefulBuilder(
        builder: (context, setState) {
          _set = setState;
          return FilledLoadingButton(
            isLoading: _loading,
            onPressed: () => taps++,
            child: const Text('Send'),
          );
        },
      ),
    ),
  );

  Future<void> loading(bool value) async {
    _set(() => _loading = value);
    await tester.pump();
  }
}

Finder get _spinner => find.byType(CircularProgressIndicator);

void main() {
  testWidgets('taps are ignored at once while busy, before any spinner', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.pump();
    await tester.tap(find.byType(FilledButton));
    expect(h.taps, 1);
    await h.loading(true);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(h.taps, 1);
    expect(_spinner, findsNothing);
    expect(find.text('Send'), findsOneWidget, reason: 'same look meanwhile');
  });

  testWidgets('the spinner appears at 300 ms, not before', (tester) async {
    final h = _Harness(tester);
    await h.pump();
    await h.loading(true);
    await tester.pump(const Duration(milliseconds: 299));
    expect(_spinner, findsNothing);
    await tester.pump(_ms);
    expect(_spinner, findsOneWidget);
  });

  testWidgets('a spinner shown stays 500 ms even if the work ends sooner', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.pump();
    await h.loading(true);
    await tester.pump(const Duration(milliseconds: 350));
    await h.loading(false);
    expect(_spinner, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 449));
    expect(_spinner, findsOneWidget);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    expect(h.taps, 0, reason: 'still busy-looking: no taps');
    await tester.pump(_ms);
    expect(_spinner, findsNothing);
    await tester.tap(find.byType(FilledButton));
    expect(h.taps, 1);
  });

  testWidgets('work that ends before 300 ms never shows the spinner', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.pump();
    await h.loading(true);
    await tester.pump(const Duration(milliseconds: 200));
    await h.loading(false);
    await tester.pump(const Duration(seconds: 1));
    expect(_spinner, findsNothing);
  });
}
