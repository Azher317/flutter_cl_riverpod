import 'dart:async';

import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/pagination/pagination_controller.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/widgets/form_fields/custom_date_picker_form_field.dart';
import 'package:app/core/widgets/form_fields/custom_drop_down_button.dart';
import 'package:app/core/widgets/form_fields/custom_paginated_drop_down_form_fied.dart';
import 'package:app/core/widgets/form_fields/custom_text_form_field.dart';
import 'package:app/core/widgets/form_fields/custom_time_picker_form_field.dart';
import 'package:app/core/widgets/form_fields/field_validation.dart';
import 'package:app/core/widgets/form_fields/image_form_field.dart';
import 'package:app/core/widgets/form_fields/password_form_field.dart';
import 'package:app/core/widgets/form_fields/phone_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

/// When each shared field shows its error (FieldValidation): never while a
/// fresh value is typed, when the user leaves it (its own picker opening
/// doesn't count), on submit, and once wrong, again on every change.
void main() {
  const needed = 'needed';
  final l10n = lookupAppLocalizations(appDefaultLocale);
  final formKey = GlobalKey<FormState>();

  String? atLeast3(String? v) => (v ?? '').length < 3 ? needed : null;
  String? notEmpty(Object? v) =>
      v == null || (v is String && v.isEmpty) ? needed : null;

  /// [field] above a plain field to move focus to ("other").
  Future<void> pumpForm(WidgetTester tester, Widget field) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await pumpApp(
      tester,
      Form(
        key: formKey,
        child: Column(
          children: [
            field,
            CustomTextFormField(
              controller: TextEditingController(),
              hintText: 'other',
            ),
          ],
        ),
      ),
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(TextField, 'other'));
    await tester.pump();
  }

  /// Types [bad] (no error yet), leaves (error), types [good] (error gone).
  Future<void> typingTiming(
    WidgetTester tester, {
    required Finder field,
    required String bad,
    required String good,
    required String error,
  }) async {
    await tester.tap(field);
    await tester.enterText(field, bad);
    await tester.pump();
    expect(find.text(error), findsNothing, reason: 'not while typing');

    await leave(tester);
    expect(find.text(error), findsOneWidget, reason: 'on leaving');

    await tester.enterText(field, good);
    await tester.pump();
    expect(find.text(error), findsNothing, reason: 'fixed: error goes');
  }

  /// A failed submit shows [error]; typing [good] clears it at once.
  Future<void> submitTiming(
    WidgetTester tester, {
    required Finder field,
    required String good,
    required String error,
  }) async {
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text(error), findsOneWidget);
    await tester.enterText(field, good);
    await tester.pump();
    expect(find.text(error), findsNothing);
  }

  Finder firstField() => find.byType(TextField).first;

  group('CustomTextFormField', () {
    Widget field() => CustomTextFormField(
      controller: TextEditingController(),
      hintText: 'name',
      validator: atLeast3,
    );

    testWidgets('quiet while typing, checked on leaving, re-checked once '
        'wrong', (tester) async {
      await pumpForm(tester, field());
      await typingTiming(
        tester,
        field: firstField(),
        bad: 'ab',
        good: 'abc',
        error: needed,
      );
    });

    testWidgets('after a failed submit, fixing it clears the error', (
      tester,
    ) async {
      await pumpForm(tester, field());
      await submitTiming(
        tester,
        field: firstField(),
        good: 'abc',
        error: needed,
      );
    });

    testWidgets('once fixed, it is quiet again while typing', (tester) async {
      await pumpForm(tester, field());
      await typingTiming(
        tester,
        field: firstField(),
        bad: 'ab',
        good: 'abc',
        error: needed,
      );
      await tester.enterText(firstField(), 'a');
      await tester.pump();
      expect(find.text(needed), findsNothing);
    });
  });

  group('PasswordFormField', () {
    Widget field() => PasswordFormField(
      controller: TextEditingController(),
      validator: atLeast3,
    );

    testWidgets('quiet while typing, checked on leaving', (tester) async {
      await pumpForm(tester, field());
      await typingTiming(
        tester,
        field: firstField(),
        bad: 'ab',
        good: 'abc',
        error: needed,
      );
    });

    testWidgets('after a failed submit, fixing it clears the error', (
      tester,
    ) async {
      await pumpForm(tester, field());
      await submitTiming(
        tester,
        field: firstField(),
        good: 'abc',
        error: needed,
      );
    });
  });

  group('PhoneFormField', () {
    Widget field() => PhoneFormField(controller: TextEditingController());

    testWidgets('quiet while typing, checked on leaving', (tester) async {
      await pumpForm(tester, field());
      await typingTiming(
        tester,
        field: firstField(),
        bad: '0770',
        good: '07701234567',
        error: l10n.validatorPhoneNumber,
      );
    });

    testWidgets('after a failed submit, fixing it clears the error', (
      tester,
    ) async {
      await pumpForm(tester, field());
      await submitTiming(
        tester,
        field: firstField(),
        good: '07701234567',
        error: l10n.validatorRequired,
      );
    });
  });

  group('picker fields: opening the picker is not leaving the field', () {
    testWidgets('CustomDatePickerFormField', (tester) async {
      final date = ValueNotifier<DateTime?>(null);
      await pumpForm(
        tester,
        CustomDatePickerFormField(
          selectedDateNotifier: date,
          labelText: 'date',
          validator: notEmpty,
        ),
      );
      await tester.tap(firstField());
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.text(needed), findsNothing, reason: 'picker open');

      // Closed without a date, then left: now it says so.
      final ctx = tester.element(find.byType(DatePickerDialog));
      await tester.tap(
        find.text(MaterialLocalizations.of(ctx).cancelButtonLabel),
      );
      await tester.pumpAndSettle();
      expect(find.text(needed), findsNothing);
      await leave(tester);
      expect(find.text(needed), findsOneWidget);

      // A date picked: the error goes.
      date.value = DateTime(2026, 4, 5);
      await tester.pump();
      await tester.pump();
      expect(find.text(needed), findsNothing);
    });

    testWidgets('CustomTimePickerFormField', (tester) async {
      final time = ValueNotifier<TimeOfDay?>(null);
      await pumpForm(
        tester,
        CustomTimePickerFormField(
          selectedTimeNotifier: time,
          labelText: 'time',
          validator: notEmpty,
        ),
      );
      await tester.tap(firstField());
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      expect(find.text(needed), findsNothing, reason: 'picker open');

      final ctx = tester.element(find.byType(TimePickerDialog));
      await tester.tap(
        find.text(MaterialLocalizations.of(ctx).cancelButtonLabel),
      );
      await tester.pumpAndSettle();
      await leave(tester);
      expect(find.text(needed), findsOneWidget);

      time.value = const TimeOfDay(hour: 9, minute: 30);
      await tester.pump();
      await tester.pump();
      expect(find.text(needed), findsNothing);
    });

    testWidgets('CustomDropdownButtonFormField', (tester) async {
      await pumpForm(
        tester,
        CustomDropdownButtonFormField<String>(
          hintText: 'pick',
          items: const [
            DropdownMenuItem(value: 'a', child: Text('A')),
            DropdownMenuItem(value: 'b', child: Text('B')),
          ],
          validator: notEmpty,
          onChanged: (_) {},
        ),
      );
      final button = find.byType(DropdownButton<String>);
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(DropdownMenuItem<String>), findsWidgets);
      expect(find.text(needed), findsNothing, reason: 'menu open');

      // Closed without a choice; then a failed submit flags it, and
      // choosing clears it at once.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text(needed), findsNothing);
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text(needed), findsOneWidget);
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('B').last);
      await tester.pumpAndSettle();
      expect(find.text(needed), findsNothing);
    });

    testWidgets('CustomPaginatedDropdownFormField', (tester) async {
      final choice = ValueNotifier<String?>(null);
      final never = Completer<Paginated<String>>();
      final paging = AppPagingController<String>(load: (_, _) => never.future);
      addTearDown(paging.dispose);
      await pumpForm(
        tester,
        CustomPaginatedDropdownFormField<String>(
          pagingController: paging,
          hintText: 'city',
          valueNotifier: choice,
          labelBuilder: (s) => s,
          validator: notEmpty,
        ),
      );
      await tester.tap(firstField());
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(needed), findsNothing, reason: 'sheet open');

      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 600));
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text(needed), findsOneWidget);
      choice.value = 'Basra';
      await tester.pump();
      await tester.pump();
      expect(find.text(needed), findsNothing);
    });
  });

  testWidgets('ImageFormField: no error until submit', (tester) async {
    final image = ValueNotifier<CroppedFile?>(null);
    await pumpForm(
      tester,
      ImageFormField.notifier(image, height: 80, imgheight: 40),
    );
    expect(find.text(l10n.validatorRequired), findsNothing);
    final field = tester.widget<FormField<CroppedFile>>(
      find.byType(FormField<CroppedFile>),
    );
    expect(field.autovalidateMode, FieldValidation.mode);
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text(l10n.validatorRequired), findsOneWidget);
  });
}
