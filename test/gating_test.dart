// The free-tier gate: 35% of the days PER PLAN, capped at 100, a rewarded
// ad opens one more day, pro opens all, and billing failure (no key, init
// error) never unlocks paid days.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/billing/billing.dart';
import 'package:walkingplan/core/billing/gating.dart';
import 'package:walkingplan/core/models/plan.dart';

void main() {
  final j = jsonDecode(File('assets/plan/plans.json').readAsStringSync())
      as Map<String, dynamic>;
  final levels = (j['levels'] as List)
      .map((e) => PlanLevel.fromJson(e as Map<String, dynamic>))
      .toList();

  test('free days are 35% per plan, capped at 100', () {
    expect(freeDaysFor(24), 9);
    expect(freeDaysFor(26), 10);
    expect(freeDaysFor(16), 6);
    expect(freeDaysFor(1000), 100);
    expect(freeDaysFor(0), 0);
    for (final level in levels) {
      final free = freeDaysFor(level.totalDays);
      expect(free / level.totalDays, greaterThanOrEqualTo(0.35),
          reason: '${level.id}: $free/${level.totalDays} free');
    }
  });

  test('paid days stay locked when billing is unconfigured or failed', () {
    // Fail-closed: gating must not depend on configured.
    expect(const BillingState(configured: false).gating, isTrue);
    expect(const BillingState(configured: true, error: 'init').gating, isTrue);
    expect(const BillingState(pro: true).gating, isFalse);
    for (final level in levels) {
      final free = freeDaysFor(level.totalDays);
      expect(isDayUnlocked(level, free - 1, pro: false, rewardedExtra: 0),
          isTrue,
          reason: '${level.id} last free day');
      expect(isDayUnlocked(level, free, pro: false, rewardedExtra: 0),
          isFalse,
          reason: '${level.id} first paid day must be locked');
    }
  });

  test('a rewarded ad opens exactly one more day; pro opens all', () {
    for (final level in levels) {
      final free = freeDaysFor(level.totalDays);
      expect(isDayUnlocked(level, free, pro: false, rewardedExtra: 1), isTrue);
      expect(
          isDayUnlocked(level, free + 1, pro: false, rewardedExtra: 1),
          isFalse);
      expect(
          unlockedDaysFor(level, pro: true, rewardedExtra: 0),
          level.totalDays);
    }
  });
}
