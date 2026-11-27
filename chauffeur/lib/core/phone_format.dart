import 'package:flutter/services.dart';

const phoneLength = 8;

/// Garde uniquement les chiffres (8 max) et les groupe par 2 : « 70 12 34 56 ».
class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > phoneLength
        ? digits.substring(0, phoneLength)
        : digits;
    final buf = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i > 0 && i.isEven) buf.write(' ');
      buf.write(capped[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

String phoneDigits(String formatted) => formatted.replaceAll(RegExp(r'\D'), '');
