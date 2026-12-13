// Weeks in a plan are named, not numbered. A bare ١ at heading size is a
// vertical stroke, the same shape as the alef in الأسبوع, so the card read
// الأسبوع ا while its own body said الأسبوع الأول.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkingplan/app.dart';
import 'package:walkingplan/core/l10n/strings.dart';
import 'package:walkingplan/core/state/app_state.dart';

final _digit = RegExp(r'[0-9٠-٩]');

void main() {
  test('every week of every plan has a name, and no digits', () {
    final ar = Strings('ar');
    final en = Strings('en');
    final raw = jsonDecode(File('assets/plan/plans.json').readAsStringSync())
        as Map<String, dynamic>;
    var seen = 0;
    for (final level in raw['levels'] as List) {
      for (final week in (level as Map<String, dynamic>)['weeks'] as List) {
        final n = (week as Map<String, dynamic>)['n'] as int;
        final title = ar.weekTitle(n);
        seen++;
        expect(_digit.hasMatch(title), isFalse,
            reason: 'week $n still shows a digit: $title');
        expect(title, startsWith('الأسبوع '));
        expect(title, isNot(endsWith('الأسبوع ')));
        expect(en.weekTitle(n), 'Week $n');
      }
    }
    expect(seen, 18, reason: 'the plans have 8, 6 and 4 weeks');
  });

  testWidgets('the plan screen names its weeks', (t) async {
    final state = const WalkProgress(
        onboarded: true,
        disclaimerAccepted: true,
        levelId: 'zero',
        nextSlot: 3,
        localeCode: 'ar',
        lastDoneAt: '2026-12-11');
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
    await t.tap(find.text('الخطة'));
    // Wait for the screen rather than for a fixed number of frames. The plan
    // screen reads its bank through a FutureProvider, and a fixed two pumps
    // was a race that a heavier suite lost: the screen was still on its
    // loading spinner when the assertions ran, so they read an empty tree.
    await _settlePlan(t);
    expect(find.textContaining('الأسبوع'), findsWidgets,
        reason: 'the plan screen did not open');
    final headings = t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? '')
        .where((d) => d.startsWith('الأسبوع'))
        .toList();
    expect(headings, isNotEmpty);
    for (final heading in headings) {
      expect(_digit.hasMatch(heading), isFalse,
          reason: 'a week heading still shows a digit: $heading');
    }
  });
}

/// Pump until the plan screen shows its list, or give up after a bounded wait.
/// A spinner animates forever, so pumpAndSettle would time out rather than
/// settle: this waits on the thing the test actually needs.
Future<void> _settlePlan(WidgetTester t) async {
  for (var i = 0; i < 40; i++) {
    await t.pump(const Duration(milliseconds: 50));
    if (t.any(find.byType(ListTile))) return;
  }
}
