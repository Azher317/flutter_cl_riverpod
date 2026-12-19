import 'package:app/core/config/app_config.dart';
import 'package:app/core/widgets/form_fields/phone_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('value sent', () {
    test('Iraqi format: any typed or pasted form becomes 07…', () {
      if (AppConfig.phoneFormat != PhoneFormat.iraqi) return;
      expect(PhoneFormField.valueOf('0770 123 4567'), '07701234567');
      expect(PhoneFormField.valueOf('+964 770 123 4567'), '07701234567');
      expect(PhoneFormField.valueOf('٠٧٧٠١٢٣٤٥٦٧'), '07701234567');
      expect(PhoneFormField.isValidText('0770 123 4567'), isTrue);
      expect(PhoneFormField.isValidText('0710 123 4567'), isFalse);
    });

    test('international format: dial code + digits without leading 0', () {
      if (AppConfig.phoneFormat != PhoneFormat.international) return;
      expect(
        PhoneFormField.valueOf('0501234567', dialCode: '+966'),
        '+966501234567',
      );
    });
  });

  group('international format: a pasted number keeps one country code', () {
    // The bug: +9647701234567 pasted became +9649647701234567.
    test('+964… pasted with +964 picked', () {
      final local = PhoneFormField.localDigits('+9647701234567', '+964');
      expect(local, '7701234567');
      expect('+964$local', '+9647701234567');
    });

    test('00964… and spaced forms too', () {
      expect(
        PhoneFormField.localDigits('00964 770 123 4567', '+964'),
        '7701234567',
      );
      expect(
        PhoneFormField.localDigits('+964 (770) 123-4567', '+964'),
        '7701234567',
      );
    });

    test('Arabic-Indic digits after the + count', () {
      expect(
        PhoneFormField.localDigits('+٩٦٤٧٧٠١٢٣٤٥٦٧', '+964'),
        '7701234567',
      );
    });

    test('a typed local number is kept as it is', () {
      expect(PhoneFormField.localDigits('07701234567', '+964'), '07701234567');
      expect(PhoneFormField.localDigits('0501234567', '+966'), '0501234567');
    });

    test('another country picked: its own code is dropped', () {
      expect(PhoneFormField.localDigits('+966501234567', '+966'), '501234567');
    });
  });

  testWidgets('Iraqi format: groups the digits as they are typed', (
    tester,
  ) async {
    if (AppConfig.phoneFormat != PhoneFormat.iraqi) return;
    final controller = TextEditingController();
    await pumpApp(tester, PhoneFormField(controller: controller));
    await tester.enterText(find.byType(TextField), '07701234567');
    expect(controller.text, '0770 123 4567');
  });

  testWidgets('an incomplete number is not flagged while typing', (
    tester,
  ) async {
    if (AppConfig.phoneFormat != PhoneFormat.iraqi) return;
    final controller = TextEditingController();
    await pumpApp(tester, PhoneFormField(controller: controller));
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '0770');
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.errorText, isNull);
  });
}
