import 'package:app/core/widgets/form_fields/field_validation.dart';
import 'package:flutter/material.dart';

/// A dropdown with the app's field look. Like every shared field it checks
/// itself when the user leaves it (opening its menu doesn't count) and, once
/// it shows an error, on every change ([FieldValidation]).
class CustomDropdownButtonFormField<T> extends StatefulWidget {
  const CustomDropdownButtonFormField({
    super.key,
    required this.items,
    required this.hintText,
    this.suffixIcon,
    this.prefixIcon,
    this.validator,
    this.fillColor,
    this.value,
    required this.onChanged,
    this.hintStyle,
    this.alignment,
  });

  final String hintText;
  final TextStyle? hintStyle;
  final Widget? suffixIcon, prefixIcon;
  final Color? fillColor;
  final String? Function(T?)? validator;
  final ValueChanged<T?>? onChanged;
  final List<DropdownMenuItem<T>>? items;
  final T? value;
  final AlignmentGeometry? alignment;

  @override
  State<CustomDropdownButtonFormField<T>> createState() =>
      _CustomDropdownButtonFormFieldState<T>();
}

class _CustomDropdownButtonFormFieldState<T>
    extends State<CustomDropdownButtonFormField<T>> {
  final _field = GlobalKey<FormFieldState<T>>();

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return ValidateOnLeave(
      field: _field,
      child: DropdownButtonFormField<T>(
        key: _field,
        alignment: w.alignment ?? AlignmentDirectional.centerStart,
        initialValue: w.value,
        items: w.items,
        decoration: InputDecoration(
          fillColor: w.fillColor,
          hintText: w.hintText,
          hintStyle: w.hintStyle,
          prefixIcon: w.prefixIcon,
          suffixIcon: w.suffixIcon,
        ),
        validator: w.validator,
        autovalidateMode: FieldValidation.mode,
        onChanged: w.onChanged,
      ),
    );
  }
}
