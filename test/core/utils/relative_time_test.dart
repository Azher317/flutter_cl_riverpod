// "5 minutes ago" reads naturally in Arabic, English and Kurdish (decided
// 2026-12-19): each language's own words and plural forms (Arabic: one, two,
// few 3–10, many 11–99), never upper-cased. Under 24 hours: minutes and
// hours; from 24 hours on, calendar days between the two dates on the
// phone's clock (UX step 9): 1 is yesterday, N is N days, so 47 hours seen
// at noon is two calendar days back. The expected texts are the spec,
// written out by hand.
import 'package:app/core/utils/time/relative_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _ages = [
  Duration(seconds: 20),
  Duration(minutes: 1),
  Duration(minutes: 2),
  Duration(minutes: 5),
  Duration(minutes: 11),
  Duration(hours: 1),
  Duration(hours: 2),
  Duration(hours: 3),
  Duration(hours: 24),
  Duration(hours: 47),
  Duration(days: 2),
  Duration(days: 3),
  Duration(days: 11),
  Duration(days: 100),
];

const _expected = {
  'ar': [
    'الآن',
    'قبل دقيقة',
    'قبل دقيقتين',
    'قبل 5 دقائق',
    'قبل 11 دقيقة',
    'قبل ساعة',
    'قبل ساعتين',
    'قبل 3 ساعات',
    'أمس',
    'قبل يومين',
    'قبل يومين',
    'قبل 3 أيام',
    'قبل 11 يومًا',
    'قبل 100 يوم',
  ],
  'en': [
    'just now',
    '1 minute ago',
    '2 minutes ago',
    '5 minutes ago',
    '11 minutes ago',
    '1 hour ago',
    '2 hours ago',
    '3 hours ago',
    'yesterday',
    '2 days ago',
    '2 days ago',
    '3 days ago',
    '11 days ago',
    '100 days ago',
  ],
  'ku': [
    'ئێستا',
    'خولەکێک لەمەوبەر',
    '2 خولەک لەمەوبەر',
    '5 خولەک لەمەوبەر',
    '11 خولەک لەمەوبەر',
    'کاتژمێرێک لەمەوبەر',
    '2 کاتژمێر لەمەوبەر',
    '3 کاتژمێر لەمەوبەر',
    'دوێنێ',
    '2 ڕۆژ لەمەوبەر',
    '2 ڕۆژ لەمەوبەر',
    '3 ڕۆژ لەمەوبەر',
    '11 ڕۆژ لەمەوبەر',
    '100 ڕۆژ لەمەوبەر',
  ],
};

void main() {
  final now = DateTime(2026, 12, 19, 12);

  for (final MapEntry(key: lang, value: texts) in _expected.entries) {
    testWidgets('$lang at 20 s, 1–11 min, 1–3 h, 24 h, 47 h and 2–100 days, seen at noon', (
      tester,
    ) async {
      late BuildContext context;
      await pumpApp(
        tester,
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
        locale: Locale(lang),
      );
      for (final (i, age) in _ages.indexed) {
        expect(
          RelativeTime.of(context, now.subtract(age), now),
          texts[i],
          reason: '$age',
        );
      }
    });
  }

  testWidgets('a time a little in the future (clock skew) is just now', (
    tester,
  ) async {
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
    expect(
      RelativeTime.of(context, now.add(const Duration(seconds: 30)), now),
      'just now',
    );
  });
}
