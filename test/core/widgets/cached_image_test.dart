// Rules for network images (.claude/rules/ui-check.md "Image sizes",
// motion-feedback.md "reduced motion"): the box has the picture's size before
// it loads, so nothing jumps; it fades in over 200 ms (at once with reduced
// motion); a failed picture offers a retry of at least 48 × 48 dp; it is
// decoded at the size shown, keeping its aspect ratio (never squashed).
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/widgets/image/box_decoded_image.dart';
import 'package:app/core/widgets/image/cached_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

/// A 1 × 1 PNG.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

final _l10n = lookupAppLocalizations(appDefaultLocale);

void main() {
  final original = CachedImage.providerFor;
  tearDown(() => CachedImage.providerFor = original);
  // A picture already in memory shows at once (no fade): start each test
  // with an empty cache.
  setUp(() {
    imageCache
      ..clear()
      ..clearLiveImages();
  });

  Future<void> pumpImage(
    WidgetTester tester,
    Widget image, {
    bool reduceMotion = false,
  }) => pumpApp(
    tester,
    Align(alignment: Alignment.topLeft, child: image),
    size: const Size(320, 640),
    disableAnimations: reduceMotion,
  );

  testWidgets('the box has the picture\'s aspect ratio before it loads', (
    tester,
  ) async {
    CachedImage.providerFor = (_, _) => MemoryImage(_png);
    await pumpImage(
      tester,
      const SizedBox(
        width: 320,
        child: CachedImage('https://example.test/a.png', aspectRatio: 16 / 9),
      ),
    );

    expect(tester.getSize(find.byType(CachedImage)), const Size(320, 180));
    await tester.runAsync(() => Future<void>.delayed(Durations.short2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getSize(find.byType(CachedImage)), const Size(320, 180));
  });

  for (final (reduceMotion, expected) in [
    (false, const Duration(milliseconds: 200)),
    (true, Duration.zero),
  ]) {
    testWidgets('reduced motion $reduceMotion: the picture fades in over '
        '${expected.inMilliseconds} ms', (tester) async {
      CachedImage.providerFor = (_, _) => MemoryImage(_png);
      await pumpImage(
        tester,
        const CachedImage('https://example.test/a.png', width: 80, height: 80),
        reduceMotion: reduceMotion,
      );

      final fade = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(fade.opacity, 0, reason: 'hidden until a frame arrives');
      expect(fade.duration, expected);

      await tester.runAsync(() => Future<void>.delayed(Durations.short2));
      await tester.pump();
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
    });
  }

  testWidgets('a failed picture offers a retry of at least 48 × 48 that '
      'loads it again', (tester) async {
    var calls = 0;
    CachedImage.providerFor = (_, _) {
      calls++;
      // Not a picture: decoding fails.
      return MemoryImage(Uint8List.fromList([calls, 1, 2, 3]));
    };
    await pumpImage(
      tester,
      const CachedImage('https://example.test/a.png', width: 120, height: 90),
    );
    await tester.runAsync(() => Future<void>.delayed(Durations.short2));
    await tester.pump();

    final retry = find.byTooltip(_l10n.retry);
    expect(retry, findsOneWidget);
    final size = tester.getSize(retry);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    final before = calls;
    await tester.tap(retry);
    await tester.pump();
    expect(calls, greaterThan(before));
  });

  testWidgets('it is decoded at the box size × the pixel ratio (capped at 2)', (
    tester,
  ) async {
    CachedImage.providerFor = (_, _) => MemoryImage(_png);
    await pumpImage(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(devicePixelRatio: 3),
          child: const CachedImage(
            'https://example.test/a.png',
            width: 80,
            height: 60,
          ),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image)).image;
    expect(image, isA<BoxDecodedImage>());
    image as BoxDecodedImage;
    // The phone is at 3×; the cap is 2.
    expect((image.width, image.height), (160, 120));
    expect(image.fit, BoxFit.cover);
  });

  group('decode size keeps the aspect ratio', () {
    // (intrinsic, box, fit) → decoded.
    final table = <(String, (int, int), (int, int), BoxFit, (int, int))>[
      (
        'wide photo in a square, cover',
        (2000, 1000),
        (200, 200),
        BoxFit.cover,
        (400, 200),
      ),
      (
        'tall photo in a square, cover',
        (1000, 2000),
        (200, 200),
        BoxFit.cover,
        (200, 400),
      ),
      (
        'wide photo in a square, contain',
        (2000, 1000),
        (200, 200),
        BoxFit.contain,
        (200, 100),
      ),
      ('fit width', (2000, 1000), (300, 50), BoxFit.fitWidth, (300, 150)),
      ('fit height', (2000, 1000), (300, 50), BoxFit.fitHeight, (100, 50)),
      (
        'fill stretches to the box anyway',
        (2000, 1000),
        (200, 200),
        BoxFit.fill,
        (200, 200),
      ),
      (
        'never larger than the picture',
        (100, 50),
        (400, 400),
        BoxFit.cover,
        (100, 50),
      ),
    ];
    for (final (name, (iw, ih), (bw, bh), fit, (ew, eh)) in table) {
      test(name, () {
        final size = decodeSizeFor(
          intrinsicWidth: iw,
          intrinsicHeight: ih,
          boxWidth: bw,
          boxHeight: bh,
          fit: fit,
        );
        expect(size, isA<ui.TargetImageSize>());
        expect((size.width, size.height), (ew, eh));
      });
    }
  });
}
