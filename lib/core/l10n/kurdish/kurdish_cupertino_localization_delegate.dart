import 'dart:async';

import 'package:app/core/l10n/kurdish/kurdish_material_localization_delegate.dart'
    show kuDateSymbols, kuLocaleDatePatterns;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_custom.dart' as date_symbol_data_custom;
import 'package:intl/date_symbols.dart' as intl;
import 'package:intl/intl.dart' as intl;

class KurdishCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const KurdishCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ku';

  @override
  Future<CupertinoLocalizations> load(Locale locale) async {
    final String localeName = intl.Intl.canonicalizedLocale(locale.toString());
    // The same pattern and symbol tables as the Material delegate: both
    // register the 'ku' locale, and the last one to load wins.
    date_symbol_data_custom.initializeDateFormattingCustom(
      locale: localeName,
      patterns: kuLocaleDatePatterns,
      symbols: intl.DateSymbols.deserializeFromMap(kuDateSymbols),
    );

    return SynchronousFuture<CupertinoLocalizations>(
      KurdishCupertinoLocalizations(
        localeName: localeName,
        // The `intl` library's NumberFormat class is generated from CLDR data
        // (see https://github.com/dart-lang/intl/blob/master/lib/number_symbols_data.dart).
        // Unfortunately, there is no way to use a locale that isn't defined in
        // this map and the only way to work around this is to use a listed
        // locale's NumberFormat symbols. So, here we use the number formats
        // for 'ar' instead.
        decimalFormat: intl.NumberFormat('#,##0.###', 'ar'),
        // The same formats Flutter's own locales use
        // (flutter_localizations GlobalCupertinoLocalizations.delegate): each
        // picker column shows one part (the day, the minute), never a date.
        fullYearFormat: intl.DateFormat.y(localeName),
        dayFormat: intl.DateFormat.d(localeName),
        weekdayFormat: intl.DateFormat.E(localeName),
        mediumDateFormat: intl.DateFormat.MMMEd(localeName),
        singleDigitHourFormat: intl.DateFormat('HH', localeName),
        singleDigitMinuteFormat: intl.DateFormat.m(localeName),
        doubleDigitMinuteFormat: intl.DateFormat('mm', localeName),
        singleDigitSecondFormat: intl.DateFormat.s(localeName),
      ),
    );
  }

  @override
  bool shouldReload(KurdishCupertinoLocalizationsDelegate old) => false;
}

/// Cupertino (iOS-style) labels and date-picker formats for Kurdish (Sorani,
/// `ku`), with the date data of the Material delegate.
class KurdishCupertinoLocalizations extends GlobalCupertinoLocalizations {
  const KurdishCupertinoLocalizations({
    super.localeName = 'ku',
    required super.fullYearFormat,
    required super.mediumDateFormat,
    required super.decimalFormat,
    required super.dayFormat,
    required super.doubleDigitMinuteFormat,
    required super.singleDigitHourFormat,
    required super.singleDigitMinuteFormat,
    required super.singleDigitSecondFormat,
    required super.weekdayFormat,
  });

  // #docregion Getters

  @override
  String get alertDialogLabel => r'ئاگادارکردنەوە';

  // #enddocregion Getters

  @override
  String get anteMeridiemAbbreviation => r'پ.ن';

  @override
  String get copyButtonLabel => r'کۆپی';

  @override
  String get cutButtonLabel => r'بڕین';

  @override
  String get modalBarrierDismissLabel => r'لادان';

  @override
  String get pasteButtonLabel => r'پەیست';

  @override
  String get postMeridiemAbbreviation => r'د.ن';

  @override
  String get selectAllButtonLabel => r'دیاریکردنی هەموو';

  static const LocalizationsDelegate<CupertinoLocalizations> delegate =
      KurdishCupertinoLocalizationsDelegate();

  @override
  String get datePickerDateOrderString => 'هەڵبژاردنی بەروار';

  @override
  String get datePickerDateTimeOrderString => 'کات هەڵبژێرە';

  @override
  String? get datePickerHourSemanticsLabelOther => 'کاتژمێری هەڵبژاردنی بەروار';

  @override
  String? get datePickerMinuteSemanticsLabelOther => 'خولەکی هەڵبژاردنی بەروار';

  @override
  String get searchTextFieldPlaceholderLabel => 'گەڕان';

  @override
  String get tabSemanticsLabelRaw => 'ماناسازی تاب';

  @override
  String? get timerPickerHourLabelOther => 'هەڵبژێرەری کاتژمێر';

  @override
  String? get timerPickerMinuteLabelOther => 'هەڵبژێرەری خولەک';

  @override
  String? get timerPickerSecondLabelOther => 'هەڵبژێرەری چرکە';

  @override
  String get todayLabel => 'ئەمڕۆ';

  @override
  String get noSpellCheckReplacementsLabel =>
      'هیچ جێگرەوەیەکی پشکنینی ڕێنووسی نییە';

  @override
  String get lookUpButtonLabel => 'بە دوادا گەڕان';

  @override
  String get menuDismissLabel => 'بەلاوە نان';

  @override
  String get searchWebButtonLabel => 'گەڕان لە وێب';

  @override
  String get shareButtonLabel => 'هاوبەشکردن';

  @override
  String get clearButtonLabel => '';

  @override
  String get backButtonLabel => 'گەڕانەوە';

  @override
  String get cancelButtonLabel => 'لابردن';

  @override
  // TODO: implement collapsedHint
  String get collapsedHint => throw UnimplementedError();

  @override
  // TODO: implement expandedHint
  String get expandedHint => throw UnimplementedError();

  @override
  // TODO: implement expansionTileCollapsedHint
  String get expansionTileCollapsedHint => throw UnimplementedError();

  @override
  // TODO: implement expansionTileCollapsedTapHint
  String get expansionTileCollapsedTapHint => throw UnimplementedError();

  @override
  // TODO: implement expansionTileExpandedHint
  String get expansionTileExpandedHint => throw UnimplementedError();

  @override
  // TODO: implement expansionTileExpandedTapHint
  String get expansionTileExpandedTapHint => throw UnimplementedError();
}
