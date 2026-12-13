// Every route in the app, laid out sideways.
//
// The hand-listed version of this test is what let the walk screen ship a
// 223-pixel overflow in landscape: the test walked three tabs and never
// pushed the route. This one reads the router's own list out of lib/app.dart,
// so a new screen cannot be added without landscape coverage, and it lays out
// every screen at a phone and a tablet size turned sideways.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/core/state/app_state.dart';
import 'package:walkingplan/features/about/disclaimer_page.dart';
import 'package:walkingplan/features/home/home_page.dart';
import 'package:walkingplan/features/levels/levels_page.dart';
import 'package:walkingplan/features/onboarding/onboarding_page.dart';
import 'package:walkingplan/features/paywall/paywall_page.dart';
import 'package:walkingplan/features/plan/plan_page.dart';
import 'package:walkingplan/features/settings/settings_page.dart';
import 'package:walkingplan/features/walk/walk_page.dart';

/// One screen per route. The router's paths are read from source below, and a
/// path with no screen here fails the first test.
final Map<String, Widget Function()> _screens = {
  '/home': () => const HomePage(),
  '/plan': () => const PlanPage(),
  '/settings': () => const SettingsPage(),
  '/onboarding': () => const OnboardingPage(),
  '/levels': () => const LevelsPage(),
  '/disclaimer': () => const DisclaimerPage(),
  '/paywall': () => const PaywallPage(args: PaywallArgs()),
  '/walk': () => const WalkPage(
      args: WalkArgs(minutes: 5, title: 'أول خطوة')),
};

Set<String> _routerPaths() {
  final src = File('lib/app.dart').readAsStringSync();
  return RegExp(r"path: '([^']+)'")
      .allMatches(src)
      .map((m) => m.group(1)!)
      .toSet();
}

Future<void> _pump(WidgetTester t, Widget child, Size physical, double dpr) async {
  final state = const WalkProgress(
    onboarded: true,
    disclaimerAccepted: true,
    levelId: 'zero',
    nextSlot: 3,
    localeCode: 'ar',
    lastDoneAt: '2026-12-11',
  );
  SharedPreferences.setMockInitialValues(
      {'walkingplan_progress_v1': jsonEncode(state.toJson())});
  final prefs = await SharedPreferences.getInstance();
  final container =
      ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  t.view.physicalSize = physical;
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.reset);
  await t.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(home: child),
  ));
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
}

void main() {
  test('every route in the router has a screen in this test', () {
    final paths = _routerPaths();
    expect(paths, isNotEmpty, reason: 'no routes were found in lib/app.dart');
    expect(paths.difference(_screens.keys.toSet()), isEmpty,
        reason: 'these routes have no landscape coverage: '
            '${paths.difference(_screens.keys.toSet())}');
    expect(_screens.keys.toSet().difference(paths), isEmpty,
        reason: 'this test covers routes the router no longer has');
  });

  for (final size in const [
    (Size(2400, 1080), 3.0, 'phone'),
    (Size(2560, 1600), 2.0, 'tablet'),
  ]) {
    for (final entry in _screens.entries) {
      testWidgets('${entry.key} lays out on a ${size.$3} turned sideways',
          (t) async {
        await _pump(t, entry.value(), size.$1, size.$2);
        expect(t.takeException(), isNull,
            reason: '${entry.key} throws in landscape on a ${size.$3}');
      });
    }
  }
}
