import 'package:app/core/utils/formatters/ascii_digits_formatter.dart';
import 'package:app/core/widgets/form_fields/field_validation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The one text field. Every field in the app is this widget or is built on
/// it (phone, date, time, dropdown); `bin/check_arch.sh` blocks a raw
/// `TextFormField` in features. Missing an option? Add a parameter here.
///
/// It checks itself when the user leaves it, and on every change once it
/// shows an error ([FieldValidation]). A number keyboard reads Arabic-Indic
/// digits as Latin ones ([LatinDigitsFormatter], before [inputFormatters]).
class CustomTextFormField extends StatefulWidget {
  const CustomTextFormField({
    super.key,
    required this.controller,
    required this.hintText,
    this.suffixIcon,
    this.prefixIcon,
    this.validator,
    this.fillColor,
    this.onChanged,
    this.maxLines = 1,
    this.minLines = 1,
    this.maxLength,
    this.obscureText = false,
    this.keyboardType,
    this.labelText,
    this.onFieldSubmitted,
    this.onTap,
    this.readOnly = false,
    this.focusNode,
    this.textInputAction = TextInputAction.done,
    this.onSaved,
    this.inputFormatters,
    this.enabledBorder,
    this.focusedBorder,
    this.contentPadding,
    this.textDirection,
    this.autofillHints,
    this.errorText,
    this.onTapOutside,
  });

  final TextEditingController? controller;
  final String hintText;
  final String? labelText;
  final Widget? suffixIcon, prefixIcon;
  final Color? fillColor;
  final String? Function(String?)? validator;
  final ValueChanged<String?>? onChanged;
  final int? maxLines, maxLength;
  final int? minLines;
  final bool obscureText;
  final TextInputType? keyboardType;
  final void Function(String)? onFieldSubmitted;
  final void Function()? onTap;
  final bool readOnly;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final void Function(String?)? onSaved;
  final List<TextInputFormatter>? inputFormatters;
  final OutlineInputBorder? enabledBorder;
  final OutlineInputBorder? focusedBorder;
  final EdgeInsets? contentPadding;

  /// Force a direction for content that always reads left to right (phone
  /// numbers, prices). The text still sits on the layout's start side.
  final TextDirection? textDirection;
  final Iterable<String>? autofillHints;

  /// Shown instead of the validator's message while non-null.
  final String? errorText;

  /// Called on a tap outside the field, e.g. to close the keyboard.
  final TapRegionCallback? onTapOutside;

  @override
  State<CustomTextFormField> createState() => _CustomTextFormFieldState();
}

class _CustomTextFormFieldState extends State<CustomTextFormField> {
  final _field = GlobalKey<FormFieldState<String>>();

  /// A number or phone keyboard: Arabic-Indic digits become Latin first.
  bool get _numeric {
    final index = widget.keyboardType?.index;
    return index == TextInputType.number.index ||
        index == TextInputType.phone.index;
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return ValidateOnLeave(
      field: _field,
      child: TextFormField(
        key: _field,
        autovalidateMode: FieldValidation.mode,
        controller: w.controller,
        inputFormatters: [
          if (_numeric) const LatinDigitsFormatter(),
          ...?w.inputFormatters,
        ],
        decoration: InputDecoration(
          contentPadding: w.contentPadding,
          fillColor: w.fillColor,
          hintText: w.hintText,
          labelText: w.labelText,
          prefixIcon: w.prefixIcon,
          suffixIcon: w.suffixIcon,
          enabledBorder: w.enabledBorder,
          focusedBorder: w.focusedBorder,
        ),
        validator: w.validator,
        forceErrorText: w.errorText,
        onTapOutside: w.onTapOutside,
        autofillHints: w.autofillHints,
        textDirection: w.textDirection,
        // The layout's start as a fixed side: `TextAlign.start` would follow
        // [textDirection], so a forced-LTR phone would sit at the far left in
        // Arabic while every other field sits on the right.
        textAlign: Directionality.of(context) == TextDirection.rtl
            ? TextAlign.right
            : TextAlign.left,
        maxLines: w.maxLines,
        minLines: w.minLines,
        onChanged: w.onChanged,
        maxLength: w.maxLength,
        obscureText: w.obscureText,
        keyboardType: w.keyboardType,
        onFieldSubmitted: w.onFieldSubmitted,
        onSaved: w.onSaved,
        onTap: w.onTap,
        readOnly: w.readOnly,
        focusNode: w.focusNode,
        textInputAction: w.textInputAction,
      ),
    );
  }
}
