// Temporary diagnostic, branch only. It builds the app the way the failing
// tests do and prints every rendered string, so the screen that actually
// appears is named instead of guessed.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/state/app_state.dart';

void main() {
  testWidgets('diag: what the home screen actually renders', (t) async {
    const state = WalkProgress(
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
    t.view.physicalSize = const Size(1500, 2600);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
        container: container, child: const WalkingPlanApp()));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    final texts = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? '')
        .where((d) => d.trim().isNotEmpty)
        .toList();
    // ignore: avoid_print
    print('DIAG widget count=${texts.length}');
    for (final s in texts.take(25)) {
      // ignore: avoid_print
      print('DIAG text: ${s.length > 60 ? s.substring(0, 60) : s}');
    }
    // ignore: avoid_print
    print('DIAG spinner=${t.any(find.byType(CircularProgressIndicator))}');
  });
}
