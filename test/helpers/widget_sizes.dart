import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_app.dart';

/// The widths every shared widget is checked at (360 and 412 wide phones) and the text scales (the default and 200%, the large-text bar).
const widgetWidths = <double>[360, 412];
const widgetTextScales = <double>[1.0, 2.0];

/// Runs [body] for [builder]'s widget in RTL at every width in
/// [widgetWidths] and every scale in [widgetTextScales], one test per
/// combination (the name says which), and fails on any overflow (Flutter
/// reports a `RenderFlex overflowed` as a test error, which is checked after
/// [body]).
///
/// The widget gets its width from the window, inside a `Scaffold` body, as it
/// would on a phone. [body] is optional: it runs after the widget is pumped.
void testWidgetAtSizes(
  String description,
  Widget Function() builder, {
  Future<void> Function(WidgetTester tester)? body,
  double height = 800,
}) {
  for (final width in widgetWidths) {
    for (final scale in widgetTextScales) {
      testWidgets('$description (RTL ${width.toInt()}w x$scale)', (
        tester,
      ) async {
        await pumpApp(
          tester,
          Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(child: builder()),
          ),
          size: Size(width, height),
          textScale: scale,
        );
        await body?.call(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
