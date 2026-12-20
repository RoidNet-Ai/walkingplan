import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ads/ad_config.dart';

/// Capture builds only: a store frame may not show an empty history.
///
/// Writes a couple of ordinary weeks on the gentle plan - three weeks of walks
/// with two days missed - so the home ring, the day count and the total are
/// real. Gated on CAPTURE_MODE, the same flag that turns ads off for the
/// screenshot job; a shipped build never calls it.
Future<void> seedCaptureHistory(SharedPreferences prefs) async {
  if (!AdConfig.captureMode) return;
  // A set also needs the screens a seeded device can no longer reach: the
  // level picker and the safety note live before the first walk, so one run
  // per locale is taken with the seed off to photograph them.
  // The seed switch carries its own release guard as well as the early return
  // above: a switch a release build can satisfy is a switch nobody re-reads
  // until a shipped app has written a fake history.
  const seed =
      bool.fromEnvironment('CAPTURE_SEED', defaultValue: true) && !kReleaseMode;
  if (!seed) return;
  if (prefs.getBool('capture_seeded') == true) return;

  String day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  final now = DateTime.now();
  final dates = <String>[];
  for (var back = 19; back >= 1; back--) {
    if (back == 11 || back == 5) continue; // two missed days, nothing dramatic
    dates.add(day(now.subtract(Duration(days: back))));
  }
  await prefs.setString(
    'walkingplan_progress_v1',
    jsonEncode({
      'themeCode': 'system',
      'localeCode': 'system',
      'onboarded': true,
      'disclaimerAccepted': true,
      'levelId': 'little',
      'nextSlot': 7,
      'lastDoneAt': dates.isEmpty ? '' : dates.last,
      'doneDates': dates,
      'totalMinutes': 214,
      'paywallShown': true,
    }),
  );
  await prefs.setBool('capture_seeded', true);
}
