import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_custom.dart' as date_symbol_data_custom;
import 'package:intl/date_symbols.dart' as intl;
import 'package:intl/intl.dart' as intl;

/// Arabic dates as Iraq reads them: the months are كانون الثاني … كانون الأول
/// (intl has no `ar_IQ`; its `ar` says يناير … ديسمبر), with Western digits
/// (decided 2026-12-19).
///
/// [install] rewrites intl's `ar` date data, so every Arabic date takes the
/// Iraqi names: `DateFormat(…, 'ar')`, `DateTimeX`, and Flutter's own date
/// and time pickers, which format through the same data. [delegate], in
/// `appLocalizationsDelegates`, installs it whenever Arabic loads.
abstract final class IraqiArabicDates {
  static const List<String> months = [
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

  /// One letter per month, for the tightest calendar headers.
  static const List<String> _narrowMonths = [
    'ك',
    'ش',
    'آ',
    'ن',
    'أ',
    'ح',
    'ت',
    'آ',
    'أ',
    'ت',
    'ت',
    'ك',
  ];

  static const LocalizationsDelegate<IraqiArabicDatesLoaded> delegate =
      _IraqiArabicDatesDelegate();

  /// Makes intl's `ar` dates Iraqi. Safe to call more than once.
  static void install() {
    // Flutter's own date data for every locale, `ar` among it (loaded once;
    // a later load would overwrite ours, so it comes first).
    GlobalMaterialLocalizations.delegate.load(const Locale('ar'));
    final arabic = intl.DateFormat.y('ar').dateSymbols;
    if (listEquals(arabic.MONTHS, months)) return;

    // `ar`'s own patterns, kept as they are: only the names change.
    final patterns = {
      for (final skeleton in _skeletons)
        skeleton: intl.DateFormat(skeleton, 'ar').pattern!,
    };
    final symbols = arabic.serializeToMap()
      ..['MONTHS'] = months
      ..['STANDALONEMONTHS'] = months
      ..['SHORTMONTHS'] = months
      ..['STANDALONESHORTMONTHS'] = months
      ..['NARROWMONTHS'] = _narrowMonths
      ..['STANDALONENARROWMONTHS'] = _narrowMonths
      ..remove('ZERODIGIT');
    date_symbol_data_custom.initializeDateFormattingCustom(
      locale: 'ar',
      symbols: intl.DateSymbols.deserializeFromMap(symbols),
      patterns: patterns,
    );
    intl.DateFormat.useNativeDigitsByDefaultFor('ar', false);
    // DateFormat keeps the last locale's symbols at hand; drop the old `ar`.
    intl.DateFormat.y('en').dateSymbols;
  }

  /// Every skeleton intl's DateFormat names (`yMMMMd`, `MMMEd`, `jm`…).
  static const List<String> _skeletons = [
    intl.DateFormat.ABBR_MONTH,
    intl.DateFormat.DAY,
    intl.DateFormat.ABBR_WEEKDAY,
    intl.DateFormat.WEEKDAY,
    intl.DateFormat.ABBR_STANDALONE_MONTH,
    intl.DateFormat.STANDALONE_MONTH,
    intl.DateFormat.NUM_MONTH,
    intl.DateFormat.NUM_MONTH_DAY,
    intl.DateFormat.NUM_MONTH_WEEKDAY_DAY,
    intl.DateFormat.ABBR_MONTH_DAY,
    intl.DateFormat.ABBR_MONTH_WEEKDAY_DAY,
    intl.DateFormat.MONTH,
    intl.DateFormat.MONTH_DAY,
    intl.DateFormat.MONTH_WEEKDAY_DAY,
    intl.DateFormat.ABBR_QUARTER,
    intl.DateFormat.QUARTER,
    intl.DateFormat.YEAR,
    intl.DateFormat.YEAR_NUM_MONTH,
    intl.DateFormat.YEAR_NUM_MONTH_DAY,
    intl.DateFormat.YEAR_NUM_MONTH_WEEKDAY_DAY,
    intl.DateFormat.YEAR_ABBR_MONTH,
    intl.DateFormat.YEAR_ABBR_MONTH_DAY,
    intl.DateFormat.YEAR_ABBR_MONTH_WEEKDAY_DAY,
    intl.DateFormat.YEAR_MONTH,
    intl.DateFormat.YEAR_MONTH_DAY,
    intl.DateFormat.YEAR_MONTH_WEEKDAY_DAY,
    intl.DateFormat.YEAR_ABBR_QUARTER,
    intl.DateFormat.YEAR_QUARTER,
    intl.DateFormat.HOUR24,
    intl.DateFormat.HOUR24_MINUTE,
    intl.DateFormat.HOUR24_MINUTE_SECOND,
    intl.DateFormat.HOUR,
    intl.DateFormat.HOUR_MINUTE,
    intl.DateFormat.HOUR_MINUTE_SECOND,
    intl.DateFormat.HOUR_MINUTE_GENERIC_TZ,
    intl.DateFormat.HOUR_MINUTE_TZ,
    intl.DateFormat.HOUR_GENERIC_TZ,
    intl.DateFormat.HOUR_TZ,
    intl.DateFormat.MINUTE,
    intl.DateFormat.MINUTE_SECOND,
    intl.DateFormat.SECOND,
  ];
}

/// What [IraqiArabicDates.delegate] loads: nothing to read, the work is
/// [IraqiArabicDates.install].
final class IraqiArabicDatesLoaded {
  const IraqiArabicDatesLoaded._();
}

class _IraqiArabicDatesDelegate
    extends LocalizationsDelegate<IraqiArabicDatesLoaded> {
  const _IraqiArabicDatesDelegate();

  // Every language (Flutter warns about a delegate type some locale lacks);
  // only Arabic has work to do.
  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<IraqiArabicDatesLoaded> load(Locale locale) {
    if (locale.languageCode == 'ar') IraqiArabicDates.install();
    return SynchronousFuture(const IraqiArabicDatesLoaded._());
  }

  @override
  bool shouldReload(_IraqiArabicDatesDelegate old) => false;
}
