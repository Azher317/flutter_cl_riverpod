// Snackbars are calm and never vanish before the user can act (UX step 9,
// decided 2026-12-19): text only (no leading icon), at most 2 lines, one at
// a time. Without an action: 4 s, longer for long text, never past 10 s.
// With an action: it stays until the user taps it or closes it.
// (This file used to pin the old rule: an action snackbar gone after 5 s.)
import 'package:app/core/messaging/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

Future<void> _app(WidgetTester tester) => pumpApp(
  tester,
  const SizedBox.expand(),
  locale: const Locale('en'),
  messenger: true,
);

/// Lets an entrance or exit animation finish (100 ms frames).
Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle();

void main() {
  group('without an action', () {
    testWidgets('a short message stays 4 s, then hides', (tester) async {
      await _app(tester);
      AppMessenger.show('Saved');
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 3700));
      // A hide that started during the wait plays out before the check.
      await _settle(tester);
      expect(find.text('Saved'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      await _settle(tester);
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('a long message stays longer, but never past 10 s', (
      tester,
    ) async {
      await _app(tester);
      final long = 'word ' * 60; // 300 characters
      AppMessenger.show(long);
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 9500));
      // A hide that started during the wait plays out before the check.
      await _settle(tester);
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 800));
      await _settle(tester);
      expect(find.byType(SnackBar), findsNothing);
    });

    test('the time grows with the text between 4 and 10 s', () {
      expect(AppMessenger.durationFor('Saved'), const Duration(seconds: 4));
      expect(AppMessenger.durationFor('x' * 60), const Duration(seconds: 4));
      expect(AppMessenger.durationFor('x' * 100), const Duration(seconds: 6));
      expect(AppMessenger.durationFor('x' * 1000), const Duration(seconds: 10));
    });
  });

  group('with an action', () {
    testWidgets('stays until the user taps the action', (tester) async {
      await _app(tester);
      var tapped = 0;
      AppMessenger.show(
        'Could not send',
        action: SnackBarAction(label: 'Retry', onPressed: () => tapped++),
      );
      await _settle(tester);
      await tester.pump(const Duration(seconds: 60));
      // A hide that started during the wait plays out before the check.
      await _settle(tester);
      expect(find.text('Could not send'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await _settle(tester);
      expect(tapped, 1);
      expect(find.text('Could not send'), findsNothing);
    });

    testWidgets('has a close button that dismisses it', (tester) async {
      await _app(tester);
      AppMessenger.show(
        'Could not send',
        action: SnackBarAction(label: 'Retry', onPressed: () {}),
      );
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.close));
      await _settle(tester);
      expect(find.text('Could not send'), findsNothing);
    });
  });

  for (final type in MessageType.values) {
    testWidgets('${type.name}: no leading icon, text only', (tester) async {
      await _app(tester);
      AppMessenger.show('Hello', type: type);
      await _settle(tester);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
    });
  }

  testWidgets('long text is cut to 2 lines', (tester) async {
    await _app(tester);
    final long = 'A rather long message that goes on. ' * 10;
    AppMessenger.show(long);
    await _settle(tester);
    final text = find.descendant(
      of: find.byType(SnackBar),
      matching: find.byType(RichText),
    );
    final paragraph = tester.renderObject<RenderParagraph>(text.first);
    expect(paragraph.maxLines, 2);
    expect(paragraph.didExceedMaxLines, isTrue);
  });

  testWidgets('one at a time: a new message replaces the one on screen', (
    tester,
  ) async {
    await _app(tester);
    AppMessenger.show('First');
    await _settle(tester);
    AppMessenger.show('Second');
    await _settle(tester);
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
  });

  group('showUndoSnackbar', () {
    testWidgets('Undo puts it back and nothing is committed', (tester) async {
      await _app(tester);
      var undone = 0;
      var committed = 0;
      final result = showUndoSnackbar(
        'Item removed',
        onUndo: () => undone++,
        onCommit: () => committed++,
      );
      await _settle(tester);
      await tester.pump(const Duration(seconds: 30));
      // A hide that started during the wait plays out before the check.
      await _settle(tester);
      expect(find.text('Item removed'), findsOneWidget, reason: 'stays');
      expect(committed, 0);

      await tester.tap(find.text('Undo'));
      await _settle(tester);
      expect(await result, isFalse);
      expect((undone, committed), (1, 0));
    });

    testWidgets('closed without Undo: committed once', (tester) async {
      await _app(tester);
      var undone = 0;
      var committed = 0;
      final result = showUndoSnackbar(
        'Item removed',
        onUndo: () => undone++,
        onCommit: () => committed++,
      );
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.close));
      await _settle(tester);
      expect(await result, isTrue);
      expect((undone, committed), (0, 1));
    });

    testWidgets('replaced by the next message: committed', (tester) async {
      await _app(tester);
      var committed = 0;
      final result = showUndoSnackbar(
        'Item removed',
        onUndo: () {},
        onCommit: () => committed++,
      );
      await _settle(tester);
      AppMessenger.show('Saved');
      await _settle(tester);
      expect(await result, isTrue);
      expect(committed, 1);
    });
  });
}
