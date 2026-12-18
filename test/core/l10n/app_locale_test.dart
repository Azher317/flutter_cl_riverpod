import 'package:app/core/config/app_config.dart';
import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const shipped = [Locale('ar'), Locale('en'), Locale('ku')];
  const fallback = Locale('en');

  Locale resolve(List<Locale>? phone) =>
      resolveAppLocale(phone, shipped, fallback: fallback);

  test('the phone language when the app ships it', () {
    expect(resolve(const [Locale('ar', 'IQ')]), const Locale('ar'));
  });

  test('the default when the phone language is not shipped', () {
    // Not the alphabetically first language (ar): the chosen default.
    expect(resolve(const [Locale('fr', 'FR')]), fallback);
  });

  test('the first shipped language in the phone\'s own order', () {
    expect(
      resolve(const [Locale('fr'), Locale('ku'), Locale('ar')]),
      const Locale('ku'),
    );
  });

  test('Sorani Kurdish on the phone (ckb) opens in Kurdish', () {
    expect(resolve(const [Locale('ckb', 'IQ')]), const Locale('ku'));
  });

  test('no phone languages at all: the default', () {
    expect(resolve(null), fallback);
  });

  test('the language chosen in the app wins', () {
    // MaterialApp passes the chosen locale as the only preferred one.
    expect(resolve(const [Locale('ar')]), const Locale('ar'));
  });

  test('a default the app does not ship falls back to a shipped one', () {
    expect(
      resolveAppLocale(
        const [Locale('fr')],
        const [Locale('en')],
        fallback: const Locale('ku'),
      ),
      const Locale('en'),
    );
  });

  testWidgets('a phone in an unshipped language opens the app in '
      'AppConfig.defaultLanguage', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    late Locale shown;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: resolveAppLocale,
        home: Builder(
          builder: (context) {
            shown = Localizations.localeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(shown, const Locale(AppConfig.defaultLanguage));
  });
}
