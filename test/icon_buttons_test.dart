// An icon button with no name is invisible to a screen reader and
// unaddressable to anything that has to find it, including a screenshot walk.
// This sweep fails on any IconButton in lib/ that has neither a tooltip nor a
// Semantics label around it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every IconButton has a name', () {
    final offenders = <String>[];
    var total = 0;
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!RegExp(r'IconButton(\.\w+)?\(').hasMatch(lines[i])) continue;
        total++;
        final window = lines.sublist(i, i + 14 > lines.length ? lines.length : i + 14).join('\n');
        final before = lines.sublist(i > 6 ? i - 6 : 0, i).join('\n');
        final named = window.contains('tooltip:') ||
            (window.contains('Semantics(') && window.contains('label:')) ||
            (before.contains('Semantics(') && before.contains('label:'));
        if (!named) offenders.add('${entity.path}:${i + 1}');
      }
    }
    expect(total, greaterThan(0), reason: 'the sweep found no icon buttons');
    expect(offenders, isEmpty,
        reason: 'these icon buttons have no accessible name:\n'
            '${offenders.join('\n')}');
  });
}
