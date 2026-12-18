import 'package:app/core/widgets/account_avatar.dart';
import 'package:app/core/widgets/app_list_tile.dart';
import 'package:app/core/widgets/buttons/rounded_button.dart';
import 'package:app/core/widgets/form_fields/app_search_field.dart';
import 'package:app/core/widgets/form_fields/custom_date_picker_form_field.dart';
import 'package:app/core/widgets/form_fields/custom_drop_down_button.dart';
import 'package:app/core/widgets/form_fields/custom_paginated_drop_down_form_fied.dart';
import 'package:app/core/widgets/form_fields/custom_time_picker_form_field.dart';
import 'package:app/core/widgets/form_fields/image_form_field.dart';
import 'package:app/core/widgets/form_fields/otp_field.dart'; // new_app:sign-in
import 'package:app/core/widgets/form_fields/password_form_field.dart'; // new_app:sign-in
import 'package:app/core/widgets/form_fields/phone_form_field.dart';
import 'package:flutter/material.dart';
import 'package:marionette_flutter/marionette_flutter.dart';

/// How the simulator check (Marionette, `marionette` CLI) sees the shared
/// widgets. Used only when `marionetteEnabled` (debug_tools.dart) is on, so
/// a release build drops it.
///
/// Built-in widgets (buttons, text fields, switches, InkWell) are found
/// without help. This adds the base's own widgets, so the element list names
/// them (`tap --type PhoneFormField`) and shows a tappable row as one line
/// with its title (`tap --text "Settings"`).
MarionetteConfiguration marionetteConfiguration(LogCollector logs) =>
    MarionetteConfiguration(
      logCollector: logs,
      isInteractiveElement: (element) => switch (element.widget) {
        AppListTile(:final onTap) => onTap != null,
        AccountAvatar(:final onTap) => onTap != null,
        RoundedButton() ||
        // Fields: listed under their own name (`tap --type PhoneFormField`);
        // the TextFormField inside is listed too, with its hint and value.
        // A plain CustomTextFormField needs no line of its own.
        PhoneFormField() ||
        PasswordFormField() || // new_app:sign-in
        OtpField() || // new_app:sign-in
        AppSearchField() ||
        CustomDatePickerFormField() ||
        CustomTimePickerFormField() ||
        CustomDropdownButtonFormField() ||
        CustomPaginatedDropdownFormField() ||
        ImageFormField() => true,
        _ => false,
      },
      // One line per tappable row, unless it shows more than its title (a
      // subtitle or a trailing value the check needs to read). A trailing
      // switch is listed either way.
      shouldStopTraversalAtElement: (element) => switch (element.widget) {
        AppListTile(:final onTap, :final subtitle, :final trailing) =>
          onTap != null &&
              subtitle == null &&
              (trailing == null || trailing is Switch),
        RoundedButton() => true,
        _ => false,
      },
      extractText: (element) => switch (element.widget) {
        AppListTile(title: Text(:final data)) => data,
        _ => null,
      },
    );
