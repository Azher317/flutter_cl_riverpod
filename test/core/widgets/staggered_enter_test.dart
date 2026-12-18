import 'package:app/core/widgets/animation/staggered_enter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // flutter_test fails a test that ends with a timer still pending. A row
  // removed before its entrance started (a deleted task, a refreshed list)
  // must not leave its start timer behind.
  testWidgets('a row removed before its entrance starts leaves no timer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: StaggeredEnter(
          key: ValueKey('row'),
          index: StaggeredEnter.maxStagger,
          child: Text('row'),
        ),
      ),
    );
    // The post-frame callback has run: the start timer is waiting.
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a row that stays still fades in', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: StaggeredEnter(
          key: ValueKey('row'),
          index: 2,
          child: Text('row'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final opacity = tester.widget<Opacity>(find.byType(Opacity));
    expect(opacity.opacity, 1);
  });
}
