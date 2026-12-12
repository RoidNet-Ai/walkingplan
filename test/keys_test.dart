// Every key used through context.tr('...') must exist in the table, in both
// locales. This is the guard that catches a raw key leaking into the UI.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every tr() key exists in en and ar', () {
    final src = File('lib/core/l10n/strings.dart').readAsStringSync();
    Set<String> keysOf(String loc) {
      final start = src.indexOf("'$loc': {");
      final end = src.indexOf('\n    },', start);
      final block = src.substring(start, end > 0 ? end : src.length);
      return RegExp(r"^      '([^']+)':", multiLine: true)
          .allMatches(block)
          .map((m) => m.group(1)!)
          .toSet();
    }

    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      for (final m in RegExp(r"\.tr\('([^']+)'").allMatches(text)) {
        used.add(m.group(1)!);
      }
    }
    expect(used, isNotEmpty);
    final en = keysOf('en');
    final ar = keysOf('ar');
    for (final k in used) {
      expect(en.contains(k), isTrue, reason: 'missing in en: $k');
      expect(ar.contains(k), isTrue, reason: 'missing in ar: $k');
    }
  });
}
