// Rule: while an image loads, CachedImage's shimmer follows the app's theme,
// not the phone's. A user who picked dark in the app on a phone set to light
// gets the dark shimmer (skeletonizer 3 reads the phone's brightness unless
// told otherwise; skeletonizer 2 read the theme's).
import 'package:app/core/widgets/image/cached_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/pump_app.dart';

void main() {
  for (final (phone, app, expected) in [
    (Brightness.light, ThemeMode.dark, const ShimmerEffect.dark()),
    (Brightness.dark, ThemeMode.light, const ShimmerEffect()),
  ]) {
    testWidgets('phone $phone, app $app: the placeholder shimmer follows the '
        'app', (tester) async {
      // The first frame only: the placeholder is up and nothing has been
      // fetched yet (tests may not reach the network).
      await pumpApp(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(platformBrightness: phone),
            child: const Center(
              child: CachedImage(
                'https://example.test/a.png',
                width: 80,
                height: 80,
              ),
            ),
          ),
        ),
        themeMode: app,
      );
      final bone = tester.element(
        find.descendant(
          of: find.byType(CachedImage),
          matching: find.byType(LayoutBuilder),
        ),
      );
      expect(Skeletonizer.of(bone).config.effect, expected);
    });
  }
}
