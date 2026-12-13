// One way for a number to reach a screen.
//
// Strings.minutes() carries the Arabic counting rule (واحدة, دقيقتان, ٥ دقائق,
// ١١ دقيقة) and planRow() puts the unit on the number. A screen that reaches for
// the raw digit converter instead bypasses both, and that is how "٥ · أول خطوة"
// happened: right number, no noun, read as a zero-minute walk.
//
// Two places may convert digits by hand, and both show a number that is not a
// duration in prose: the walk timer's clock and the home ring's big numeral,
// which has its label underneath it. Anything else is a new exception and has
// to be argued for here.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowed = {
  'lib/features/walk/walk_page.dart', // the timer's clock, m:ss
  'lib/features/home/home_page.dart', // the ring's numeral, labelled beneath
};

void main() {
  test('no screen converts digits by hand outside the two that may', () {
    final call = RegExp(r'''\.d\(['"]''');
    final offenders = <String>[];
    final seen = <String>{};
    for (final entity in Directory('lib/features').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll('\\', '/');
      for (final line in entity.readAsLinesSync()) {
        if (!call.hasMatch(line)) continue;
        if (_allowed.contains(path)) {
          seen.add(path);
          continue;
        }
        offenders.add('$path: ${line.trim()}');
      }
    }
    expect(offenders, isEmpty,
        reason: 'these screens convert digits themselves instead of going '
            'through Strings.minutes or Strings.planRow:\n'
            '${offenders.join('\n')}');
    expect(seen, _allowed,
        reason: 'the allowlist names a file that no longer converts digits; '
            'drop it so the exception list stays true');
  });

  test('the helpers that must be used are the ones with the rule in them', () {
    final strings = File('lib/core/l10n/strings.dart').readAsStringSync();
    expect(strings.contains('String minutes(int n)'), isTrue);
    expect(strings.contains('String planRow(int n, String title)'), isTrue);
    expect(strings.contains("'دقيقتان'"), isTrue,
        reason: 'the dual form is what makes two minutes read as Arabic');
  });
}
