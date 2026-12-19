import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/form_fields/phone_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

/// One Iraqi mobile check in the app (decided 2026-12-19): the form
/// validator and PhoneFormField accept and refuse the same numbers, in the
/// 07XX XXX XXXX form people type.
void main() {
  final l10n = lookupAppLocalizations(appDefaultLocale);

  testWidgets('the form validator agrees with PhoneFormField', (tester) async {
    late BuildContext context;
    await pumpApp(
      tester,
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    );
    final check = context.validator.iraqiPhoneNumber(context).build();

    for (final good in [
      '07701234567',
      '0770 123 4567',
      '+9647701234567',
      '٠٧٧٠١٢٣٤٥٦٧',
    ]) {
      expect(check(good), isNull, reason: good);
      expect(PhoneFormField.isValidText(good), isTrue, reason: good);
    }
    for (final bad in ['07101234567', '0770123', '0880 123 4567']) {
      expect(check(bad), l10n.validatorPhoneNumber, reason: bad);
      expect(PhoneFormField.isValidText(bad), isFalse, reason: bad);
    }
  });
}
