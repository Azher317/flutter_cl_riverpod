import 'package:app/core/widgets/app_list_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_sizes.dart';

final _chevron = find.byIcon(Icons.chevron_right);

/// Whether the chevron is drawn mirrored (pointing left).
bool _chevronIsMirrored(WidgetTester tester) => tester
    .widgetList<Transform>(
      find.descendant(of: _chevron, matching: find.byType(Transform)),
    )
    .any((t) => t.transform.storage[0] == -1);

Widget _tile({VoidCallback? onTap, Widget? trailing, bool chevron = true}) =>
    Scaffold(
      body: AppListTile(
        title: const Text('Row'),
        onTap: onTap,
        trailing: trailing,
        chevron: chevron,
      ),
    );

void main() {
  testWidgets('a tappable row shows a chevron', (tester) async {
    await pumpApp(tester, _tile(onTap: () {}));
    expect(_chevron, findsOneWidget);
  });

  testWidgets('a row without onTap shows none', (tester) async {
    await pumpApp(tester, _tile());
    expect(_chevron, findsNothing);
  });

  testWidgets('its own trailing widget replaces the chevron', (tester) async {
    await pumpApp(
      tester,
      _tile(onTap: () {}, trailing: const Icon(Icons.check)),
    );
    expect(_chevron, findsNothing);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('chevron: false hides it', (tester) async {
    await pumpApp(tester, _tile(onTap: () {}, chevron: false));
    expect(_chevron, findsNothing);
  });

  // new_app:arabic-start
  testWidgets('Arabic (right-to-left): points left', (tester) async {
    await pumpApp(tester, _tile(onTap: () {}), locale: const Locale('ar'));
    expect(_chevronIsMirrored(tester), isTrue);
  });
  // new_app:arabic-end

  // new_app:english-start
  testWidgets('English (left-to-right): points right', (tester) async {
    await pumpApp(tester, _tile(onTap: () {}), locale: const Locale('en'));
    expect(_chevronIsMirrored(tester), isFalse);
  });
  // new_app:english-end

  testWidgetAtSizes(
    'a long row with leading, subtitle and chevron fits',
    () => Material(
      child: AppListTile(
        leading: const Icon(Icons.local_florist_outlined),
        title: const Text('A very long row title that has to wrap somewhere'),
        subtitle: const Text('And a subtitle that is long as well, too long'),
        onTap: () {},
      ),
    ),
  );
}
