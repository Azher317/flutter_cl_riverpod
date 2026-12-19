import 'dart:ui';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';

/// The language the app opens in ([AppConfig.defaultLanguage]): used when the
/// phone's languages include none the app ships.
Locale get appDefaultLocale => const Locale(AppConfig.defaultLanguage);

/// Picks the app's language (`MaterialApp.localeListResolutionCallback`).
///
/// - The person chose a language in the app: `MaterialApp.locale` is set and
///   arrives here as the only entry of [preferred], so it wins.
/// - Otherwise the phone's languages, in the person's order: the first one
///   the app ships. Sorani Kurdish reports itself as `ckb` (iOS, Android);
///   the app calls it `ku`.
/// - None of them: [fallback], the default chosen in bin/new_app.sh.
Locale resolveAppLocale(
  List<Locale>? preferred,
  Iterable<Locale> supported, {
  Locale? fallback,
}) {
  final codes = {for (final l in supported) l.languageCode};
  for (final locale in preferred ?? const <Locale>[]) {
    final code = locale.languageCode == 'ckb' ? 'ku' : locale.languageCode;
    if (codes.contains(code)) return Locale(code);
  }
  final chosen = fallback ?? appDefaultLocale;
  return codes.contains(chosen.languageCode) ? chosen : supported.first;
}

/// The language the app is showing now, outside the widget tree (e.g. for
/// the `Accept-Language` header): [chosenCode] from settings when set, else
/// the phone's languages ([phone], default: the platform's), picked by the
/// same [resolveAppLocale] rules `MaterialApp` uses.
Locale shownAppLocale(String? chosenCode, {List<Locale>? phone}) =>
    resolveAppLocale(
      chosenCode != null
          ? [Locale(chosenCode)]
          : phone ?? PlatformDispatcher.instance.locales,
      AppLocalizations.supportedLocales,
    );
