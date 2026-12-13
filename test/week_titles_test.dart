// Weeks in a plan are named, not numbered. A bare ١ at heading size is a
// vertical stroke, the same shape as the alef in الأسبوع, so the card read
// الأسبوع ا while its own body said الأسبوع الأول.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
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
    await _waitForBank(t);
    await t.tap(find.text('الخطة'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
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

/// Wait for the plan bank to arrive. The screen reads it through a
/// FutureProvider, and inside a widget test the asset read only advances on the
/// real event loop: pumping fake time alone does not complete it once the file
/// is large enough, so the assertions used to run against a spinner. This
/// alternates real time with a frame until the spinner is gone.
Future<void> _waitForBank(WidgetTester t) async {
  for (var i = 0; i < 40; i++) {
    if (!t.any(find.byType(CircularProgressIndicator))) return;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  }
}
