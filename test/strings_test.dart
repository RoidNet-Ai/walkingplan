import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The two tables must cover the same strings, with one deliberate exception:
// plural forms. English uses two of them (one, other) and Arabic uses six
// (zero, one, two, few, many, other), because that is how the two languages
// count. A language is not missing a translation when it does not use a form
// its grammar has no slot for, so the rule is: the base keys match exactly, and
// every plural form belongs to a base key that exists in both languages.
const forms = ['zero', 'one', 'two', 'few', 'many', 'other'];
const englishForms = ['one', 'other'];

String baseOf(String key) {
  for (final f in forms) {
    if (key.endsWith('_$f')) return key.substring(0, key.length - f.length - 1);
  }
  return key;
}

void main() {
  test('en and ar string tables cover the same strings', () {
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
    expect(ar, isNotEmpty);

    final enBase = en.map(baseOf).toSet();
    final arBase = ar.map(baseOf).toSet();
    expect(enBase.difference(arBase), isEmpty,
        reason: 'a string exists in English and not in Arabic');
    expect(arBase.difference(enBase), isEmpty,
        reason: 'a string exists in Arabic and not in English');

    // Every form row hangs off a base key that both languages have.
    for (final key in {...en, ...ar}) {
      final base = baseOf(key);
      if (base == key) continue;
      expect(enBase, contains(base),
          reason: '$key is a plural form with no base string in English');
      expect(arBase, contains(base),
          reason: '$key is a plural form with no base string in Arabic');
    }

    // And each language has the forms it actually counts with.
    final enFormed = en.where((k) => k != baseOf(k)).map(baseOf).toSet();
    final arFormed = ar.where((k) => k != baseOf(k)).map(baseOf).toSet();
    expect(enFormed, arFormed,
        reason: 'the same strings are pluralised in both languages, or the '
            'helper is asked for a form one of them never defines');
    for (final base in arFormed) {
      expect(ar, containsAll(forms.map((f) => '${base}_$f')),
          reason: '$base is pluralised but Arabic is missing one of its six '
              'forms');
      expect(en, containsAll(englishForms.map((f) => '${base}_$f')),
          reason: '$base is pluralised but English is missing one or other');
    }
  });
}
