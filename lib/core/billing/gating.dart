import '../models/plan.dart';

/// Free-tier rule (Muhammad, 2026-12-12, generalised to all apps):
/// 35% of the days PER PLAN, capped at 100 open days per plan. A rewarded
/// ad unlocks 1 extra day in that plan. Pro unlocks everything.
///
/// Ceil, so a small plan never drops below the promised 35%:
/// zero 24 days -> 9 free, little 26 -> 10 free, most 16 -> 6 free.
int freeDaysFor(int totalDays) {
  if (totalDays <= 0) return 0;
  final free = (totalDays * 35 / 100).ceil();
  return free > 100 ? 100 : free;
}

/// How many leading days of [level] are open for this user.
int unlockedDaysFor(
  PlanLevel level, {
  required bool pro,
  required int rewardedExtra,
}) {
  if (pro) return level.totalDays;
  final open = freeDaysFor(level.totalDays) + rewardedExtra;
  return open > level.totalDays ? level.totalDays : open;
}

/// The single gate every entry point reads: home, plan list, walk route.
/// Fail-closed: [pro] comes from the cached/verified entitlement only, so
/// a RevenueCat failure or a missing key keeps paid days locked.
bool isDayUnlocked(
  PlanLevel level,
  int slotIndex, {
  required bool pro,
  required int rewardedExtra,
}) =>
    slotIndex < unlockedDaysFor(level, pro: pro, rewardedExtra: rewardedExtra);
