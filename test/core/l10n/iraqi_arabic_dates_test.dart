import 'package:app/core/utils/extensions/date_time_extensions.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

/// Arabic dates read the Iraqi way (decided 2026-12-19): كانون الثاني …
/// كانون الأول, never يناير … ديسمبر, in the app's own dates and in the
/// pickers, with Western digits.
void main() {
  // The owner's list, January to December.
  const iraqiMonths = [
    'كانون الثاني',
    'شباط',
    'آذار',
    'نيسان',
    'أيار',
    'حزيران',
    'تموز',
    'آب',
    'أيلول',
    'تشرين الأول',
    'تشرين الثاني',
    'كانون الأول',
  ];
  const egyptianMonths = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'ديسمبر'];

  group('the app\'s own dates', () {
    for (var m = 1; m <= 12; m++) {
      test('month $m is ${iraqiMonths[m - 1]}', () {
        final date = DateTime(2026, m, 5);
        expect(date.formatLongDate('ar'), contains(iraqiMonths[m - 1]));
        expect(date.formatMonthYear('ar'), '${iraqiMonths[m - 1]} 2026');
        expect(date.formatDayMonth('ar'), contains(iraqiMonths[m - 1]));
      });
    }

    test('Western digits, and no Egyptian month name', () {
      final text = DateTime(2026, 12, 25).formatLongDate('ar');
      expect(text, contains('25'));
      expect(text, contains('2026'));
      expect(text, isNot(matches(RegExp('[٠-٩]'))));
      for (final name in egyptianMonths) {
        expect(text, isNot(contains(name)));
      }
      expect(DateTime(2026, 4, 5).formatDate('ar'), '2026/04/05');
    });

    test('English is unchanged', () {
      expect(DateTime(2026, 4, 5).formatLongDate('en'), 'April 5, 2026');
    });
  });

  testWidgets('the Material date picker shows the Iraqi month', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showDatePicker(
            context: context,
            initialDate: DateTime(2026, 4, 5),
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
          ),
          child: const Text('open'),
        ),
      ),
      locale: const Locale('ar'),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('نيسان'), findsWidgets);
    expect(find.textContaining('أبريل'), findsNothing);
  });

  testWidgets('the iOS-style picker and Material labels use them too', (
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
      locale: const Locale('ar'),
    );
    final cupertino = CupertinoLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    for (var m = 1; m <= 12; m++) {
      expect(cupertino.datePickerMonth(m), iraqiMonths[m - 1]);
    }
    expect(
      material.formatMonthYear(DateTime(2026, 7)),
      '${iraqiMonths[6]} 2026',
    );
  });
}
