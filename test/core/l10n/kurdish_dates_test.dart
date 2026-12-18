import 'package:app/core/l10n/kurdish/kurdish_cupertino_localization_delegate.dart';
import 'package:app/core/l10n/kurdish/kurdish_material_localization_delegate.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kurdish dates in the Material widgets (date picker header, date fields).
/// The short patterns were 'MM/DD/YY' and 'MM/DD', where DD is the day of
/// the YEAR: 18 December showed as 12/352/26. Kurdish writes Eastern Arabic
/// digits: 18 is ١٨, 352 is ٣٥٢.
void main() {
  late MaterialLocalizations ku;
  late CupertinoLocalizations kuCupertino;

  setUpAll(() async {
    // iOS-style labels first: the Material dates must not take their table.
    kuCupertino = await KurdishCupertinoLocalizations.delegate.load(
      const Locale('ku'),
    );
    ku = await KurdishMaterialLocalizations.delegate.load(const Locale('ku'));
  });

  final date = DateTime(2026, 12, 18);

  test('the short date shows the day of the month, not of the year', () {
    final text = ku.formatShortDate(date);
    expect(text, contains('١٨'));
    expect(text, isNot(contains('٣٥٢')));
  });

  test('month and day shows the day of the month', () {
    final text = ku.formatShortMonthDay(date);
    expect(text, contains('١٨'));
    expect(text, isNot(contains('٣٥٢')));
  });

  test('a date early in the year shows its own day', () {
    // 5 February is day 36 of the year.
    final text = ku.formatShortMonthDay(DateTime(2026, 2, 5));
    expect(text, contains('٥'));
    expect(text, isNot(contains('٣٦')));
  });

  test('a date typed into the date picker reads back as the same day', () {
    // The picker's input mode shows and parses the compact date.
    final typed = ku.formatCompactDate(date);
    expect(ku.parseCompactDate(typed), date);
  });

  test('Material dates keep the Kurdish patterns after the iOS-style '
      'labels load', () {
    // Both delegates register the 'ku' locale; the iOS one used to bring a
    // Norwegian table ("18." for the 18th).
    expect(ku.formatShortMonthDay(date), isNot(contains('.')));
  });

  test('the iOS-style picker columns show one part each', () {
    expect(kuCupertino.datePickerDayOfMonth(18), isNot(contains('٢٠٢٦')));
    expect(kuCupertino.datePickerDayOfMonth(18), isNot(contains('.')));
    expect(kuCupertino.datePickerMinute(5), '٠٥');
  });
}
