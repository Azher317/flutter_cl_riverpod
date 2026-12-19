import 'package:app/core/utils/formatters/ascii_digits_formatter.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// A whole-number amount field: groups the digits as they're typed
/// (`1500000` → `1,500,000`). Arabic-Indic digits (٠–٩, ۰–۹) count as
/// digits. Read the amount back with [PriceFormatter.valueOf].
class PriceFormatter extends TextInputFormatter {
  const PriceFormatter();

  // Western digits and a plain comma in every language (our decision).
  static final NumberFormat _grouped = NumberFormat('#,##0', 'en');

  /// The amount in [text] (`1,500,000`, `١٬٥٠٠٬٠٠٠`), or null when empty.
  static int? valueOf(String text) =>
      int.tryParse(AsciiDigitsFormatter.digitsOf(text));

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final latin = AsciiDigitsFormatter.latinDigits(newValue.text);
    final unformatted = latin.replaceAll(',', '');

    if (unformatted.isEmpty) return newValue.copyWith(text: '');

    final number = int.tryParse(unformatted);
    if (number == null) return oldValue;

    final newText = _grouped.format(number);
    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}
