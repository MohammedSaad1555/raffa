import 'package:flutter/services.dart';

/// Converts Arabic-Indic (٠-٩) and Persian (۰-۹) digits to Latin, and the
/// Arabic decimal/thousands separators to '.', so numbers typed on an Arabic
/// keyboard are accepted instead of being silently dropped.
String normalizeDigits(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(0x30 + r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(0x30 + r - 0x06F0);
    } else if (r == 0x066B || r == 0x060C || r == 0x2C) {
      b.write('.'); // ٫  ،  ,
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// Put this BEFORE any digit filter in `inputFormatters`.
class ArabicDigitsFormatter extends TextInputFormatter {
  const ArabicDigitsFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = normalizeDigits(newValue.text);
    if (text == newValue.text) return newValue;
    return newValue.copyWith(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
