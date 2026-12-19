import 'package:flutter/services.dart';

/// Keeps digits only; Arabic-Indic (٠–٩) and Eastern Arabic-Indic (۰–۹)
/// become ASCII, so an Arabic keyboard types numbers the API understands.
///
/// Every numeric field uses it (or [LatinDigitsFormatter], or a formatter
/// built on [latinDigits]): never `FilteringTextInputFormatter.digitsOnly`,
/// which drops the digits an Arabic keyboard types (`bin/check_arch.sh`).
class AsciiDigitsFormatter extends TextInputFormatter {
  const AsciiDigitsFormatter();

  /// [text]'s digits, in ASCII.
  static String digitsOf(String text) =>
      latinDigits(text).replaceAll(RegExp('[^0-9]'), '');

  /// [text] with ٠–٩ and ۰–۹ as 0–9, the Arabic decimal sign (٫) as `.` and
  /// the Arabic thousands sign (٬) as `,`; everything else unchanged.
  static String latinDigits(String text) {
    final buffer = StringBuffer();
    for (final r in text.runes) {
      if (r >= 0x0660 && r <= 0x0669) {
        buffer.writeCharCode(r - 0x0660 + 0x30);
      } else if (r >= 0x06F0 && r <= 0x06F9) {
        buffer.writeCharCode(r - 0x06F0 + 0x30);
      } else if (r == 0x066B) {
        buffer.write('.');
      } else if (r == 0x066C) {
        buffer.write(',');
      } else {
        buffer.writeCharCode(r);
      }
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = digitsOf(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Turns Arabic-Indic digits into Latin ones and keeps everything else
/// (a sign, a decimal point). `CustomTextFormField` puts it first on every
/// number keyboard, so a field's own formatters and validator only ever see
/// 0–9. Each replaced character is one UTF-16 unit, so the caret stays put.
class LatinDigitsFormatter extends TextInputFormatter {
  const LatinDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = AsciiDigitsFormatter.latinDigits(newValue.text);
    return text == newValue.text ? newValue : newValue.copyWith(text: text);
  }
}
