import 'package:app/core/utils/formatters/ascii_digits_formatter.dart';
import 'package:app/core/utils/formatters/price_formatter.dart';
import 'package:app/core/widgets/form_fields/custom_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

/// An Arabic keyboard types ٠–٩ (Arabic-Indic) and a Persian one ۰–۹; every
/// numeric field reads them as 0–9 (decided 2026-12-19).
void main() {
  TextEditingValue typed(
    TextInputFormatter f,
    String text, [
    String old = '',
  ]) => f.formatEditUpdate(
    TextEditingValue(text: old),
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    ),
  );

  group('PriceFormatter', () {
    const price = PriceFormatter();

    test('Arabic-Indic digits group as an amount', () {
      expect(typed(price, '١٥٠٠٠٠٠').text, '1,500,000');
    });

    test('Persian digits group as an amount', () {
      expect(typed(price, '۲۵۰۰').text, '2,500');
    });

    test('one more digit typed after an Arabic grouped amount', () {
      expect(typed(price, '١٬٥٠٠٠', '1,500').text, '15,000');
    });

    test('Latin digits still work; letters are refused', () {
      expect(typed(price, '1000').text, '1,000');
      expect(typed(price, '1,000x', '1,000').text, '1,000');
    });

    test('valueOf reads every digit set back as the amount', () {
      expect(PriceFormatter.valueOf('1,500,000'), 1500000);
      expect(PriceFormatter.valueOf('١٬٥٠٠٬٠٠٠'), 1500000);
      expect(PriceFormatter.valueOf('۱۲۳'), 123);
      expect(PriceFormatter.valueOf(''), isNull);
    });
  });

  group('number fields', () {
    Future<TextEditingController> pumpNumberField(
      WidgetTester tester, {
      List<TextInputFormatter>? formatters,
      TextInputType keyboard = TextInputType.number,
    }) async {
      final controller = TextEditingController();
      await pumpApp(
        tester,
        CustomTextFormField(
          controller: controller,
          hintText: 'n',
          keyboardType: keyboard,
          inputFormatters: formatters,
        ),
      );
      return controller;
    }

    testWidgets('a digits field keeps Arabic-Indic digits as 0–9', (
      tester,
    ) async {
      final c = await pumpNumberField(
        tester,
        formatters: const [AsciiDigitsFormatter()],
      );
      await tester.enterText(find.byType(TextField), '٠٧٧٠');
      expect(c.text, '0770');
    });

    testWidgets('a digits field keeps Persian digits as 0–9', (tester) async {
      final c = await pumpNumberField(
        tester,
        formatters: const [AsciiDigitsFormatter()],
      );
      await tester.enterText(find.byType(TextField), '۱۲۳');
      expect(c.text, '123');
    });

    testWidgets('a price field reads Arabic-Indic digits', (tester) async {
      final c = await pumpNumberField(
        tester,
        formatters: const [PriceFormatter()],
      );
      await tester.enterText(find.byType(TextField), '٢٥٠٠٠');
      expect(c.text, '25,000');
    });

    testWidgets('a number field with its own filter still gets 0–9 first', (
      tester,
    ) async {
      // A caller's filter that knows only Latin digits and a point.
      final c = await pumpNumberField(
        tester,
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      );
      await tester.enterText(find.byType(TextField), '١٢٫٥');
      expect(c.text, '12.5');
    });
  });
}
