// Latin digits everywhere: plan content rendered in Arabic must not carry
// Arabic-Indic digits. The converter is the guard; this checks it over the
// real content.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/l10n/digits.dart';

final _arabicIndic = RegExp(r'[٠-٩]');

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

  test('Arabic plan content renders with Latin digits only', () {
    expect(arabicFields.length, greaterThan(20));
    final offenders = arabicFields.entries
        .where((e) => _arabicIndic.hasMatch(latinDigits(e.value)))
        .map((e) => '${e.key}: ${e.value}')
        .toList();
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
