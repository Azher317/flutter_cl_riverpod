// "Option A" (UX step 9, decided 2026-12-19): one branded look, with the
// system controls iOS users expect inside the shared widgets only. On iPhone
// and iPad: the iOS switch, alert, activity indicator, date and time wheels
// and back chevron; elsewhere the Material ones. Screens never choose.
import 'package:app/core/widgets/app_switch.dart';
import 'package:app/core/widgets/buttons/filled_loading_button.dart';
import 'package:app/core/widgets/custom_app_bar.dart';
import 'package:app/core/widgets/form_fields/custom_date_picker_form_field.dart';
import 'package:app/core/widgets/form_fields/custom_time_picker_form_field.dart';
import 'package:app/core/widgets/overlay/app_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);
final _android = TargetPlatformVariant.only(TargetPlatform.android);

bool get _onIos => defaultTargetPlatform == TargetPlatform.iOS;

Future<void> _pump(WidgetTester tester, Widget child) => pumpApp(
  tester,
  ProviderScope(child: child),
  locale: const Locale('en'),
  size: const Size(390, 844),
);

void main() {
  for (final variant in [_ios, _android]) {
    testWidgets('AppSwitch is the platform switch', (tester) async {
      await _pump(tester, AppSwitch(value: true, onChanged: (_) {}));
      expect(find.byType(CupertinoSwitch), _onIos ? findsOneWidget : findsNothing);
    }, variant: variant);

    testWidgets('a confirm dialog is the platform alert', (tester) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showConfirmDialog(
              context,
              title: 'Delete?',
              confirmLabel: 'Delete',
              destructive: true,
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(
        find.byType(CupertinoAlertDialog),
        _onIos ? findsOneWidget : findsNothing,
      );
      // Material's alert draws a Dialog; the iOS one doesn't.
      expect(find.byType(Dialog), _onIos ? findsNothing : findsOneWidget);
      if (_onIos) {
        final delete = tester.widget<CupertinoDialogAction>(
          find.widgetWithText(CupertinoDialogAction, 'Delete'),
        );
        expect(delete.isDestructiveAction, isTrue);
      }
    }, variant: variant);

    testWidgets('the loading button spins with the platform spinner', (
      tester,
    ) async {
      await _pump(
        tester,
        FilledLoadingButton(
          isLoading: true,
          onPressed: () {},
          child: const Text('Send'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byType(CupertinoActivityIndicator),
        _onIos ? findsOneWidget : findsNothing,
      );
    }, variant: variant);

    testWidgets('the date field opens the platform picker', (tester) async {
      await _pump(
        tester,
        CustomDatePickerFormField(
          selectedDateNotifier: ValueNotifier(DateTime(2026, 12, 19)),
          labelText: 'Date',
        ),
      );
      await tester.tap(find.text('Date'));
      await tester.pumpAndSettle();
      expect(
        find.byType(CupertinoDatePicker),
        _onIos ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(DatePickerDialog),
        _onIos ? findsNothing : findsOneWidget,
      );
    }, variant: variant);

    testWidgets('the time field opens the platform picker', (tester) async {
      await _pump(
        tester,
        CustomTimePickerFormField(
          selectedTimeNotifier: ValueNotifier(
            const TimeOfDay(hour: 9, minute: 30),
          ),
          labelText: 'Time',
        ),
      );
      await tester.tap(find.text('Time'));
      await tester.pumpAndSettle();
      expect(
        find.byType(CupertinoDatePicker),
        _onIos ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(TimePickerDialog),
        _onIos ? findsNothing : findsOneWidget,
      );
    }, variant: variant);

    testWidgets('the back button draws the platform arrow', (tester) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            appBar: customAppBar(context, leading: LeadingButton.flatIcon),
          ),
        ),
      );
      expect(
        find.byIcon(_onIos ? Icons.arrow_back_ios : Icons.arrow_back),
        findsOneWidget,
      );
    }, variant: variant);
  }

  testWidgets('iOS date wheel: Done returns the date shown', (tester) async {
    final date = ValueNotifier<DateTime?>(DateTime(2026, 12, 19));
    await _pump(
      tester,
      CustomDatePickerFormField(selectedDateNotifier: date, labelText: 'Date'),
    );
    await tester.tap(find.text('Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(date.value, DateTime(2026, 12, 19));
    expect(find.byType(CupertinoDatePicker), findsNothing);
  }, variant: _ios);
}
