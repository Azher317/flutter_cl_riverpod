import 'package:app/core/config/app_config.dart';
import 'package:flutter/widgets.dart';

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
