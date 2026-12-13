import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/models/plan.dart';

void main() {
  final j = jsonDecode(File('assets/plan/plans.json').readAsStringSync())
      as Map<String, dynamic>;
  final levels = (j['levels'] as List)
      .map((e) => PlanLevel.fromJson(e as Map<String, dynamic>))
      .toList();

  test('three levels with the promised lengths', () {
    expect(levels.length, 3);
    expect(levels[0].id, 'zero');
    expect(levels[0].weeks.length, 8);
    expect(levels[1].id, 'little');
    expect(levels[1].weeks.length, 6);
    expect(levels[2].id, 'most');
    expect(levels[2].weeks.length, 4);
  });

  test('every day is complete in both languages', () {
    for (final level in levels) {
      expect(level.totalDays, greaterThanOrEqualTo(16), reason: level.id);
      for (final week in level.weeks) {
        for (final day in week.days) {
          expect(day.minutes, inInclusiveRange(5, 60), reason: level.id);
          expect(day.pace, anyOf('easy', 'steady'));
          for (final s in [
            day.titleEn,
            day.titleAr,
            day.whyEn,
            day.whyAr,
            day.outdoorEn,
            day.outdoorAr,
            day.indoorEn,
            day.indoorAr,
          ]) {
            expect(s.trim(), isNotEmpty, reason: '${level.id}/${week.number}');
          }
          expect(day.titleAr, matches(RegExp(r'[\u0600-\u06FF]')));
        }
      }
    }
  });

  test('minutes never jump by more than six inside a level', () {
    for (final level in levels) {
      final slots = level.slots;
      for (var i = 1; i < slots.length; i++) {
        final delta = slots[i].day.minutes - slots[i - 1].day.minutes;
        expect(delta, lessThanOrEqualTo(6), reason: '${level.id} at $i');
      }
    }
  });

  test('no duplicate day titles inside a level', () {
    for (final level in levels) {
      final seen = <String>{};
      for (final slot in level.slots) {
        expect(seen.add(slot.day.titleEn), isTrue,
            reason: '${level.id}: ${slot.day.titleEn}');
      }
    }
  });

  test('no body, calorie or weight language in the content', () {
    final raw = File('assets/plan/plans.json').readAsStringSync().toLowerCase();
    expect(raw, isNotEmpty, reason: 'the subject of this test must not be empty, or it passes over nothing');
    for (final word in [
      'calorie',
      'kcal',
      'weight loss',
      'lose weight',
      'bmi',
      'سعرة',
      'سعرات',
      'وزن',
      'كيلوغرام',
      'دهون',
    ]) {
      expect(raw.contains(word), isFalse, reason: word);
    }
  });
}
