// "Updated X ago" reads naturally in every shipped language, with each
// language's plural forms (Arabic: one / two / few / many), and redraws
// itself as time passes (UX step 3). The expected texts are the spec, written
// out by hand, so a wrong plural form fails here.
import 'package:app/core/widgets/state_ui/last_updated_label.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _ages = [
  Duration.zero,
  Duration(minutes: 1),
  Duration(minutes: 2),
  Duration(minutes: 11),
  Duration(hours: 3),
];

const _expected = {
  'en': [
    'Updated just now',
    'Updated 1 minute ago',
    'Updated 2 minutes ago',
    'Updated 11 minutes ago',
    'Updated 3 hours ago',
  ],
  'ar': [
    'تم التحديث الآن',
    'تم التحديث قبل دقيقة',
    'تم التحديث قبل دقيقتين',
    'تم التحديث قبل 11 دقيقة',
    'تم التحديث قبل 3 ساعات',
  ],
  'ku': [
    'ئێستا نوێکرایەوە',
    'خولەکێک لەمەوبەر نوێکرایەوە',
    '2 خولەک لەمەوبەر نوێکرایەوە',
    '11 خولەک لەمەوبەر نوێکرایەوە',
    '3 کاتژمێر لەمەوبەر نوێکرایەوە',
  ],
};

String _shown(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byType(LastUpdatedLabel),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  for (final MapEntry(key: lang, value: texts) in _expected.entries) {
    testWidgets('$lang: 0, 1, 2, 11 minutes and 3 hours', (tester) async {
      for (final (i, age) in _ages.indexed) {
        await pumpApp(
          tester,
          LastUpdatedLabel(clock.now().subtract(age)),
          locale: Locale(lang),
        );
        expect(_shown(tester), texts[i], reason: '$age');
      }
    });
  }

  testWidgets('redraws itself each minute', (tester) async {
    await pumpApp(
      tester,
      LastUpdatedLabel(clock.now()),
      locale: const Locale('en'),
    );
    expect(_shown(tester), 'Updated just now');
    await tester.pump(const Duration(minutes: 1));
    expect(_shown(tester), 'Updated 1 minute ago');
    await tester.pump(const Duration(minutes: 1));
    expect(_shown(tester), 'Updated 2 minutes ago');
  });
}
