// Dialog buttons (UX step 9, decided 2026-12-19): Cancel / Keep is a plain
// text button in the normal colour; only the destructive choice is drawn in
// the error colour, and a non-destructive confirm is not.
import 'dart:async';

import 'package:app/core/widgets/overlay/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

/// The colour the label is drawn in.
Color? _colour(WidgetTester tester, String label) =>
    tester.renderObject<RenderParagraph>(find.text(label)).text.style?.color;

Future<ColorScheme> _open(WidgetTester tester, {required bool destructive}) async {
  late BuildContext context;
  await pumpApp(
    tester,
    Builder(
      builder: (c) {
        context = c;
        return const SizedBox();
      },
    ),
    locale: const Locale('en'),
  );
  unawaited(
    showConfirmDialog(
      context,
      title: 'Delete photo?',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      destructive: destructive,
    ),
  );
  await tester.pumpAndSettle();
  return Theme.of(context).colorScheme;
}

void main() {
  testWidgets('destructive: Keep is plain, only Delete is red', (
    tester,
  ) async {
    final scheme = await _open(tester, destructive: true);
    expect(_colour(tester, 'Keep'), isNot(scheme.error));
    expect(_colour(tester, 'Keep'), scheme.primary);
    expect(_colour(tester, 'Delete'), scheme.error);
  });

  testWidgets('not destructive: neither button is red', (tester) async {
    final scheme = await _open(tester, destructive: false);
    expect(_colour(tester, 'Keep'), isNot(scheme.error));
    expect(_colour(tester, 'Delete'), isNot(scheme.error));
  });
}
