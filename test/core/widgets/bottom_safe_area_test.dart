// Under edge-to-edge, lists keep clear of the gesture bar / home indicator
// (UX step 9, decided 2026-12-19). A ListView given its own padding stops
// adding the screen's bottom inset by itself, so ContentBox's padding carries
// it and screens add to it (`padding + EdgeInsets...`), never replace it.
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/widgets/layout/content_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _bottomInset = 34.0; // an iPhone's home indicator

void main() {
  testWidgets('the last row of a ContentBox list ends above the home '
      'indicator', (tester) async {
    await pumpApp(
      tester,
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          padding: EdgeInsets.only(bottom: _bottomInset),
        ),
        child: ContentBox(
          builder: (context, padding) => ListView(
            padding:
                padding + const EdgeInsets.symmetric(vertical: Insets.medium),
            children: [
              for (var i = 0; i < 40; i++)
                SizedBox(height: 60, child: Text('row $i')),
            ],
          ),
        ),
      ),
      size: const Size(390, 844),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -10000));
    await tester.pumpAndSettle();
    final screen = tester.getSize(find.byType(ListView));
    final last = tester.getRect(find.text('row 39'));
    expect(
      screen.height - last.bottom,
      greaterThanOrEqualTo(_bottomInset + Insets.medium),
    );
  });

  testWidgets('ContentBox hands its builder the bottom inset', (
    tester,
  ) async {
    late EdgeInsets given;
    await pumpApp(
      tester,
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          padding: EdgeInsets.only(bottom: _bottomInset),
        ),
        child: ContentBox(
          builder: (context, padding) {
            given = padding;
            return const SizedBox();
          },
        ),
      ),
      size: const Size(390, 844),
    );
    expect(given.bottom, _bottomInset);
    expect(given.top, 0);
  });
}
