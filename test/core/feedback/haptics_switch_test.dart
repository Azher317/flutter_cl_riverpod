// The app has a "Vibration" setting, on by default (UX step 9, decided
// 2026-12-19): when it is off, AppHaptics plays nothing, everywhere. It is
// saved like the theme and language, and AppSwitch (the switch that shows
// it) plays a selection haptic only while it is on.
import 'package:app/core/feedback/app_haptics.dart';
import 'package:app/core/settings/app_settings_provider.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/widgets/app_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/haptics.dart';
import '../../helpers/pump_app.dart';

Future<ProviderContainer> _container() async {
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('switched off, no kind plays; on again, they play', (
    tester,
  ) async {
    final log = recordHaptics(tester);
    AppHaptics.enabled = false;
    AppHaptics.selection();
    AppHaptics.success();
    AppHaptics.error();
    expect(log, isEmpty);

    AppHaptics.enabled = true;
    AppHaptics.error();
    expect(log, [HapticKind.error]);
  });

  testWidgets('on by default; turning it off is saved and followed at once', (
    tester,
  ) async {
    final log = recordHaptics(tester);
    final container = await _container();
    expect(container.read(settingsProvider).hapticsEnabled, isTrue);
    expect(AppHaptics.enabled, isTrue);

    await container.read(settingsProvider.notifier).setHapticsEnabled(false);
    AppHaptics.selection();
    expect(log, isEmpty);

    // The next launch reads it back before anything can vibrate.
    AppHaptics.enabled = true;
    final relaunch = await _container();
    expect(relaunch.read(settingsProvider).hapticsEnabled, isFalse);
    AppHaptics.selection();
    expect(log, isEmpty);
  });

  testWidgets('AppSwitch plays a selection haptic only while vibration is on', (
    tester,
  ) async {
    final log = recordHaptics(tester);
    var value = false;
    await pumpApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) => AppSwitch(
          label: 'Wi-Fi',
          value: value,
          onChanged: (on) => setState(() => value = on),
        ),
      ),
      locale: const Locale('en'),
    );
    await tester.tap(find.text('Wi-Fi'));
    await tester.pump();
    expect(value, isTrue);
    expect(log, [HapticKind.selection]);

    AppHaptics.enabled = false;
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Wi-Fi'));
    await tester.pump();
    expect(value, isFalse);
    expect(log, [HapticKind.selection]);
  });
}
