// "Updated X ago" reads naturally in every shipped language, with each
// language's plural forms (Arabic: one / two / few / many), and redraws
// itself as time passes (UX step 3). From 24 hours on it counts calendar
// days (UX step 9), so the ages are seen from a fixed noon: 24 and 25 hours
// back are both yesterday. The expected texts are the spec, written out by
// hand, so a wrong plural form fails here.
import 'package:app/core/widgets/state_ui/last_updated_label.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _ages = [
  Duration.zero,
  Duration(minutes: 1),
  Duration(minutes: 2),
  Duration(minutes: 11),
  Duration(hours: 3),
  Duration(hours: 24),
  Duration(hours: 25),
  Duration(days: 2),
  Duration(days: 3),
  Duration(days: 11),
];

const _expected = {
  'en': [
    'Updated just now',
    'Updated 1 minute ago',
    'Updated 2 minutes ago',
    'Updated 11 minutes ago',
    'Updated 3 hours ago',
    'Updated yesterday',
    'Updated yesterday',
    'Updated 2 days ago',
    'Updated 3 days ago',
    'Updated 11 days ago',
  ],
  'ar': [
    'تم التحديث الآن',
    'تم التحديث قبل دقيقة',
    'تم التحديث قبل دقيقتين',
    'تم التحديث قبل 11 دقيقة',
    'تم التحديث قبل 3 ساعات',
    'تم التحديث أمس',
    'تم التحديث أمس',
    'تم التحديث قبل يومين',
    'تم التحديث قبل 3 أيام',
    'تم التحديث قبل 11 يومًا',
  ],
  'ku': [
    'ئێستا نوێکرایەوە',
    'خولەکێک لەمەوبەر نوێکرایەوە',
    '2 خولەک لەمەوبەر نوێکرایەوە',
    '11 خولەک لەمەوبەر نوێکرایەوە',
    '3 کاتژمێر لەمەوبەر نوێکرایەوە',
    'دوێنێ نوێکرایەوە',
    'دوێنێ نوێکرایەوە',
    '2 ڕۆژ لەمەوبەر نوێکرایەوە',
    '3 ڕۆژ لەمەوبەر نوێکرایەوە',
    '11 ڕۆژ لەمەوبەر نوێکرایەوە',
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
    testWidgets('$lang: 0, 1, 2, 11 minutes, 3 hours, 24 and 25 hours, '
        '2, 3 and 11 days', (tester) async {
      // A fixed noon: with calendar days, "25 hours ago" seen just after
      // midnight would be two dates back.
      await withClock(Clock.fixed(DateTime(2026, 12, 19, 12)), () async {
        for (final (i, age) in _ages.indexed) {
          await pumpApp(
            tester,
            LastUpdatedLabel(clock.now().subtract(age)),
            locale: Locale(lang),
          );
          expect(_shown(tester), texts[i], reason: '$age');
        }
      });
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

  // Readable everywhere (CI, 2026-12-19): at 10 px the label's Arabic glyphs
  // are mostly blended edge pixels, which Linux measured at 3.8:1 though the
  // colour itself is far above 4.5. It is at least the theme's smallest body
  // size, in a colour at least 4.5:1 on the page, in light and dark.
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('ar, ${mode.name}: body size or larger, 4.5:1 on the page', (
      tester,
    ) async {
      await pumpApp(
        tester,
        Scaffold(body: LastUpdatedLabel(clock.now())),
        locale: const Locale('ar'),
        themeMode: mode,
      );
      final context = tester.element(find.byType(LastUpdatedLabel));
      final theme = Theme.of(context);
      final style = tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(LastUpdatedLabel),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(
        style.fontSize,
        greaterThanOrEqualTo(theme.textTheme.bodySmall!.fontSize!),
      );
      final page = theme.scaffoldBackgroundColor;
      final fg = style.color!.computeLuminance();
      final bg = page.computeLuminance();
      final ratio =
          (fg > bg ? fg + 0.05 : bg + 0.05) / (fg > bg ? bg + 0.05 : fg + 0.05);
      expect(ratio, greaterThanOrEqualTo(4.5));
    });
  }
}
