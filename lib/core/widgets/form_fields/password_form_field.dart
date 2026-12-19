import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/form_fields/custom_text_form_field.dart';
import 'package:flutter/material.dart';

/// A password field with a show/hide button, built on [CustomTextFormField].
/// Password managers fill it ([autofillHints]: a sign-up or change screen
/// passes `AutofillHints.newPassword`); put it in an `AutofillGroup` with
/// the account field so they save both.
class PasswordFormField extends StatefulWidget {
  const PasswordFormField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.validator,
    this.focusNode,
    this.onFieldSubmitted,
    this.errorText,
    this.textInputAction,
    this.autofillHints = const [AutofillHints.password],
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final String? Function(String?)? validator;
  final FocusNode? focusNode;
  final void Function(String)? onFieldSubmitted;

  /// The caller's own error (e.g. the server's 422 for this field).
  final String? errorText;
  final TextInputAction? textInputAction;
  final Iterable<String> autofillHints;

  @override
  State<PasswordFormField> createState() => _PasswordFormFieldState();
}

class _PasswordFormFieldState extends State<PasswordFormField> {
  bool isObscure = true;

  @override
  Widget build(BuildContext context) {
    return CustomTextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      onFieldSubmitted: widget.onFieldSubmitted,
      errorText: widget.errorText,
      textInputAction: widget.textInputAction ?? TextInputAction.done,
      autofillHints: widget.autofillHints,
      hintText: widget.hint ?? context.l10n.typeYourPasswordHere,
      labelText: widget.label,
      obscureText: isObscure,
      validator: widget.validator,
      suffixIcon: IconButton(
        // Read out and shown on long press: an icon alone says nothing.
        tooltip: isObscure
            ? context.l10n.showPassword
            : context.l10n.hidePassword,
        onPressed: () => setState(() => isObscure = !isObscure),
        icon: Icon(
          isObscure ? Icons.visibility_off : Icons.visibility,
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
