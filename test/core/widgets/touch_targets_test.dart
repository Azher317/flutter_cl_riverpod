// Everything tappable is at least 48 × 48 dp, and icon-only buttons say what
// they do (UX step 9, decided 2026-12-19). The text button theme used to
// shrink to its label and the checkbox to its 18 px box; the main buttons
// were a fixed 52 high and clipped large text.
import 'package:app/core/widgets/custom_app_bar.dart';
import 'package:app/core/widgets/form_fields/password_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

Future<void> _pump(WidgetTester tester, Widget child, {double scale = 1}) =>
    pumpApp(
      tester,
      ProviderScope(child: Center(child: child)),
      locale: const Locale('en'),
      size: const Size(390, 844),
      textScale: scale,
    );

void main() {
  testWidgets('a text button with a one-letter label is 48 × 48', (
    tester,
  ) async {
    await _pump(tester, TextButton(onPressed: () {}, child: const Text('X')));
    final size = tester.getSize(find.byType(TextButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('a checkbox taps in 48 × 48', (tester) async {
    await _pump(tester, Checkbox(value: true, onChanged: (_) {}));
    expect(tester.getSize(find.byType(Checkbox)), const Size(48, 48));
  });

  testWidgets('an icon button is 48 × 48', (tester) async {
    await _pump(
      tester,
      IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
    );
    final size = tester.getSize(find.byType(IconButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  for (final leading in LeadingButton.values) {
    testWidgets('back (${leading.name}) is 48 × 48 and says "Back"', (
      tester,
    ) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => SizedBox(
            height: 200,
            child: Scaffold(appBar: customAppBar(context, leading: leading)),
          ),
        ),
      );
      final button = find.byType(IconButton);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(find.byTooltip('Back'), findsOneWidget);
    });
  }

  testWidgets('the password eye says what it does, and changes', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      SizedBox(
        width: 360,
        child: PasswordFormField(controller: TextEditingController()),
      ),
    );
    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a main button grows with large text instead of clipping', (
    tester,
  ) async {
    await _pump(
      tester,
      SizedBox(
        width: 300,
        child: FilledButton(onPressed: () {}, child: const Text('Continue')),
      ),
      scale: 3.1,
    );
    final button = tester.getSize(find.byType(FilledButton));
    final label = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byType(RichText),
      ),
    );
    expect(button.height, greaterThan(52));
    expect(label.size.height, lessThanOrEqualTo(button.height));
    expect(tester.takeException(), isNull);
  });
}
