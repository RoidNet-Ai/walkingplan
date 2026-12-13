// The indoor alternative is the version a walker reads on a bad-weather day,
// and that is the person most likely to be walking at home, so it has to say
// something each time. On 2026-12-13 the file held nine distinct sentences
// across 66 walks: a third of the plan repeated itself to the person reading
// it indoors. This test keeps the repetition from coming back.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raw = File('assets/plan/plans.json').readAsStringSync();
  final j = jsonDecode(raw) as Map<String, dynamic>;
  final days = <Map<String, dynamic>>[];
  for (final level in j['levels'] as List) {
    for (final week in (level as Map<String, dynamic>)['weeks'] as List) {
      for (final day in (week as Map<String, dynamic>)['days'] as List) {
        days.add(day as Map<String, dynamic>);
      }
    }
  }

  test('every walk carries an indoor alternative of its own', () {
    expect(days.length, 66, reason: 'the plan changed length, read this test');
    for (final key in ['indoorEn', 'indoorAr']) {
      final texts = days.map((d) => (d[key] as String).trim()).toList();
      final repeated = <String>[];
      final seen = <String>{};
      for (final t in texts) {
        if (!seen.add(t)) repeated.add(t);
      }
      expect(repeated, isEmpty,
          reason: '$key repeats, so the plan says the same thing twice: '
              '${repeated.take(3).join(" / ")}');
    }
  });

  test('the Arabic is Arabic, not the English line left in place', () {
    final latin = RegExp(r'[A-Za-z]');
    final offenders = <String>[];
    for (final d in days) {
      final ar = d['indoorAr'] as String;
      final en = d['indoorEn'] as String;
      if (latin.hasMatch(ar)) offenders.add('${d['titleEn']}: $ar');
      if (ar == en) offenders.add('${d['titleEn']}: same text in both fields');
      if (ar.trim().split(RegExp(r'\s+')).length < 4) {
        offenders.add('${d['titleEn']}: the Arabic line is too short to be prose');
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
