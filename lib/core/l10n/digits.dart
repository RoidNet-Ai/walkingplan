/// Arabic-Indic digits, for every numeral a user sees in the Arabic UI.
///
/// The rule is app-wide: in Arabic, numbers are written ٠١٢٣٤٥٦٧٨٩, and a
/// decimal uses the Arabic separator ٫. Latin digits are what a developer
/// types, not what a parent reads.
const List<String> arabicIndicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Rewrites every Latin digit in [text] as its Arabic-Indic counterpart, and a
/// decimal point between two digits as ٫. Text that is already Arabic-Indic is
/// left alone, so converting twice is harmless.
String arabicDigits(String text) {
  if (text.isEmpty) return text;
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    final code = char.codeUnitAt(0);
    if (code >= 0x30 && code <= 0x39) {
      buffer.write(arabicIndicDigits[code - 0x30]);
      continue;
    }
    final isDecimalPoint = (char == '.' || char == ',') &&
        i > 0 &&
        i + 1 < text.length &&
        _isDigit(text[i - 1]) &&
        _isDigit(text[i + 1]);
    if (isDecimalPoint) {
      buffer.write(char == '.' ? '٫' : '٬');
      continue;
    }
    buffer.write(char);
  }
  return buffer.toString();
}

bool _isDigit(String char) {
  final code = char.codeUnitAt(0);
  if (code >= 0x30 && code <= 0x39) return true;
  return arabicIndicDigits.contains(char);
}
