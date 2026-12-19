import 'package:app/core/l10n/iraqi_arabic_dates.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The app's date and time texts. Pass the app's language as [locale]
/// (`context.locale`): Arabic dates use the Iraqi month names (كانون الثاني,
/// شباط … [IraqiArabicDates]) and every language keeps Western digits.
/// "5 minutes ago" is `RelativeTime` (relative_time.dart), not here.
extension DateTimeX on DateTime {
  /// `2026/04/05`.
  String formatDate([String? locale]) =>
      DateFormat('yyyy/MM/dd', _ready(locale)).format(this);

  /// `09:30 AM`, with the language's AM/PM.
  String formatTime([String? locale]) =>
      DateFormat('hh:mm a', _ready(locale)).format(this);

  /// The day of the week: `الأحد`, `Sunday`.
  String formatDOW([String? locale]) =>
      DateFormat('EEEE', _ready(locale)).format(this);

  /// `2026/04/05 09:30`.
  String format([String? locale]) =>
      DateFormat('yyyy/MM/dd hh:mm', _ready(locale)).format(this);

  /// The date with its month's name: `5 نيسان 2026`, `April 5, 2026`.
  String formatLongDate(String locale) =>
      DateFormat.yMMMMd(_ready(locale)).format(this);

  /// The month and year: `نيسان 2026`, `April 2026`.
  String formatMonthYear(String locale) =>
      DateFormat.yMMMM(_ready(locale)).format(this);

  /// The day and month: `5 نيسان`, `April 5`.
  String formatDayMonth(String locale) =>
      DateFormat.MMMMd(_ready(locale)).format(this);
}

/// [locale], with Arabic's Iraqi month names in place before it's used
/// outside a screen (a screen has them already, from the app's delegates).
String? _ready(String? locale) {
  if (locale != null && locale.startsWith('ar')) IraqiArabicDates.install();
  return locale;
}

extension TimeOfDayX on TimeOfDay {
  String format24Hour() {
    final hour = this.hour.toString().padLeft(2, '0');
    final minute = this.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
