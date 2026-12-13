// A reviewer's one-star complaint about the app they came from was that it
// would not work in landscape: it turned upside down, or only ran in portrait.
// These tests hold this app to the same bar on a phone and a tablet turned
// sideways: every main screen lays out without overflow and without throwing.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/state/app_state.dart';

Future<void> _pump(WidgetTester t, Size physical, double dpr) async {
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
    child: const WalkingPlanApp(),
  ));
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
}

Future<void> _walk(WidgetTester t, String label) async {
  final tab = find.text(label);
  expect(tab, findsWidgets, reason: '"$label" is not reachable in landscape');
  await t.tap(tab.first);
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
  expect(t.takeException(), isNull,
      reason: 'landscape layout threw on "$label"');
}

void main() {
  testWidgets('every screen lays out on a phone turned sideways', (t) async {
    await _pump(t, const Size(2400, 1080), 3);
    expect(t.takeException(), isNull, reason: 'home threw in landscape');
    await _walk(t, 'الخطة');
    await _walk(t, 'الإعدادات');
    await _walk(t, 'اليوم');
  });

  testWidgets('every screen lays out on a tablet turned sideways', (t) async {
    await _pump(t, const Size(2560, 1600), 2);
    expect(t.takeException(), isNull, reason: 'home threw in landscape');
    await _walk(t, 'الخطة');
    await _walk(t, 'الإعدادات');
    await _walk(t, 'اليوم');
  });
}
