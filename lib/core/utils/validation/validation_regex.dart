import 'package:flutter/services.dart';

final englishLettersOnly = FilteringTextInputFormatter.allow(
  RegExp('[a-zA-Z]'),
);

final asciiOnly = FilteringTextInputFormatter.allow(RegExp('[ -~]'));
