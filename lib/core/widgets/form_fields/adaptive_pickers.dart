import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/overlay/custom_modal_bottom_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// The height of the iOS wheel sheet: Apple's picker (216) plus the Done row.
const double _wheelSheetHeight = 216 + 64;

bool _apple(BuildContext context) => switch (Theme.of(context).platform) {
  TargetPlatform.iOS || TargetPlatform.macOS => true,
  _ => false,
};

/// Picks a date the platform's way: the iOS wheel in a sheet with **Done**
/// on iPhone and iPad, Material's calendar dialog elsewhere. `null` when
/// dismissed. Used by `CustomDatePickerFormField`; features use that field.
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  if (!_apple(context)) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
  }
  var value = initial;
  return _wheelSheet<DateTime>(
    context,
    picker: CupertinoDatePicker(
      mode: CupertinoDatePickerMode.date,
      initialDateTime: initial,
      minimumDate: first,
      maximumDate: last,
      onDateTimeChanged: (d) => value = d,
    ),
    result: () => value,
  );
}

/// Picks a time the platform's way: the iOS wheel (12 or 24 h, as the
/// phone is set) on Apple platforms, Material's clock dialog elsewhere.
Future<TimeOfDay?> showAppTimePicker(
  BuildContext context, {
  required TimeOfDay initial,
}) {
  if (!_apple(context)) {
    return showTimePicker(context: context, initialTime: initial);
  }
  final now = DateTime.now();
  var value = DateTime(
    now.year,
    now.month,
    now.day,
    initial.hour,
    initial.minute,
  );
  return _wheelSheet<TimeOfDay>(
    context,
    picker: CupertinoDatePicker(
      mode: CupertinoDatePickerMode.time,
      initialDateTime: value,
      use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      onDateTimeChanged: (d) => value = d,
    ),
    result: () => TimeOfDay.fromDateTime(value),
  );
}

Future<T?> _wheelSheet<T>(
  BuildContext context, {
  required Widget picker,
  required T Function() result,
}) => customModalBottomSheet<T>(
  context,
  height: _wheelSheetHeight,
  child: Builder(
    builder: (context) => Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: Insets.small),
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(result()),
              child: Text(context.l10n.done),
            ),
          ),
        ),
        Expanded(child: picker),
      ],
    ),
  ),
);
