import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether this app supports tablets. `bin/new_app.sh` sets it to false for a
/// phone-only app; [testAtScreenSizes] then checks phone sizes only.
const appSupportsTablets = true;

/// The window sizes every screen is checked at for overflow: the two small
/// phones the apps target, and (tablet apps) an iPad in both orientations.
const phoneSizes = <String, Size>{
  'phone 375x667': Size(375, 667),
  'phone 360x640': Size(360, 640),
};

const tabletSizes = <String, Size>{
  'tablet 834x1194': Size(834, 1194),
  'tablet 1194x834': Size(1194, 834),
};

/// Runs [body] once per size as its own test, so a failure names the size.
/// Tablet apps get the tablet sizes too ([appSupportsTablets]); [tablets]
/// overrides that for one test. [wide] false leaves out the
/// sideways tablet (840 and up), for a test of the one-pane look that a wide
/// window replaces with panes (its own tests cover that size).
void testAtScreenSizes(
  String description,
  Future<void> Function(WidgetTester tester, Size size) body, {
  bool tablets = appSupportsTablets,
  bool wide = true,
}) {
  final sizes = {
    ...phoneSizes,
    if (tablets)
      for (final e in tabletSizes.entries)
        if (wide || e.value.width < 840) e.key: e.value,
  };
  for (final entry in sizes.entries) {
    testWidgets(
      '$description (${entry.key})',
      (tester) => body(tester, entry.value),
    );
  }
}
