import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every language the app ships is ready on the first frame. A delegate
/// whose load() is a real Future (an `async` load returning a
/// SynchronousFuture) left the app blank for a frame in Kurdish, and broke
/// every test that taps right after pumping in an app that opens in Kurdish.
void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('${locale.languageCode} is ready on the first frame', (
      tester,
    ) async {
      var built = false;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              built = true;
              return Text(MaterialLocalizations.of(context).okButtonLabel);
            },
          ),
        ),
      );
      expect(built, isTrue);
    });
  }
}
