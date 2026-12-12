import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('en and ar string tables have the same keys', () {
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

    final en = keysOf('en');
    final ar = keysOf('ar');
    expect(en, isNotEmpty);
    expect(en.difference(ar), isEmpty);
    expect(ar.difference(en), isEmpty);
  });
}
