import 'package:flutter/widgets.dart';

/// When every shared field checks itself, so filling a form stays calm:
///
/// - Never while the user is still typing a fresh value.
/// - When the user leaves the field (next field, keyboard closed, tap
///   elsewhere): [ValidateOnLeave], Flutter's `AutovalidateMode.onUnfocus`
///   with one difference: opening the field's own picker (a date dialog, a
///   dropdown menu, a sheet) is not leaving it.
/// - On submit (`formKey.submit()` in common_extensions.dart).
/// - Once a field shows an error (it was left wrong, or a submit failed), on
///   every change, so the error goes as soon as it's fixed: [mode].
abstract final class FieldValidation {
  /// The `autovalidateMode` of every shared field.
  static const AutovalidateMode mode =
      AutovalidateMode.onUserInteractionIfError;
}

/// Checks [field] when focus leaves [child], unless a route was pushed over
/// the field's own one (its picker opened, or the page was left).
class ValidateOnLeave extends StatelessWidget {
  const ValidateOnLeave({super.key, required this.field, required this.child});

  final GlobalKey<FormFieldState<Object?>> field;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (hasFocus) {
        if (hasFocus || !context.mounted) return;
        if (ModalRoute.isCurrentOf(context) == false) return;
        field.currentState?.validate();
      },
      child: child,
    );
  }
}
