import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/iraqi_arabic_dates.dart';
import 'package:app/core/l10n/kurdish/kurdish_cupertino_localization_delegate.dart'; // new_app:kurdish
import 'package:app/core/l10n/kurdish/kurdish_material_localization_delegate.dart'; // new_app:kurdish
import 'package:app/core/l10n/kurdish/kurdish_widget_localization_delegate.dart'; // new_app:kurdish
import 'package:flutter/widgets.dart';

export 'package:app/core/l10n/kurdish/kurdish_material_localization_delegate.dart'; // new_app:kurdish

/// Every delegate the app's languages need: the app's strings plus Flutter's
/// own widgets, and for Kurdish the hand-written Material, Widgets and
/// Cupertino delegates Flutter lacks. The one list for `MaterialApp`,
/// `pumpApp`, `renderScreen` and any test that builds its own MaterialApp:
/// a copy without the Kurdish ones breaks every Material widget in an app
/// that opens in Kurdish. Arabic dates take the Iraqi month names
/// ([IraqiArabicDates]), in the pickers too.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  ...AppLocalizations.localizationsDelegates,
  IraqiArabicDates.delegate,
  KurdishMaterialLocalizations.delegate, // new_app:kurdish
  KurdishWidgetLocalizations.delegate, // new_app:kurdish
  KurdishCupertinoLocalizations.delegate, // new_app:kurdish
];
