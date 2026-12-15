/// Latin digits (0-9) in every language, including Arabic UI (owner rule
/// 2026-12-15). Content that arrives with Arabic-Indic digits is rewritten
/// to Latin so no screen, screenshot or store asset ever shows ٠١٢٣٤٥٦٧٨٩.
const List<String> arabicIndicDigits = [
  '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
];

/// Rewrites Arabic-Indic digits (and the Arabic decimal separator) to Latin.
String latinDigits(String text) {
  if (text.isEmpty) return text;
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    final idx = arabicIndicDigits.indexOf(char);
    if (idx >= 0) {
      buffer.write('$idx');
    } else if (char == '٫') {
      buffer.write('.');
    } else if (char == '٬') {
      buffer.write(',');
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}
