// Every numeral a parent reads is Arabic-Indic, and most of what they read
// comes from plans.json rather than the string table. This checks the source,
// so a screen nobody thought to walk cannot smuggle a Latin digit in.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _latinDigit = RegExp(r'[0-9]');

void main() {
  final raw = jsonDecode(File('assets/plan/plans.json').readAsStringSync());
  final arabicFields = <String, String>{};

  void walk(Object? value, String path) {
    if (value is String) {
      if (path.endsWith('Ar') || path.endsWith('Ar]')) arabicFields[path] = value;
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        walk(value[i], '$path[$i]');
      }
    } else if (value is Map) {
      value.forEach((k, v) => walk(v, '$path.$k'));
    }
  }

  walk(raw, 'plans');

  test('the plan content itself has no Latin digits in Arabic', () {
    final offenders = arabicFields.entries
        .where((e) => _latinDigit.hasMatch(e.value))
        .map((e) => '${e.key}: ${e.value}')
        .toList();
    expect(arabicFields.length, greaterThan(20),
        reason: 'the sweep did not find the Arabic fields');
    expect(offenders, isEmpty,
        reason: 'Latin digits in Arabic content:\n${offenders.join('\n')}');
  });
}
