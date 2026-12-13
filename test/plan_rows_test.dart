// A plan row shows a number with its noun. In Almarai ٥ is a ring with a dot
// inside it and ٠ is a bare diamond dot, so "٥ · أول خطوة" read as a
// zero-minute walk even though the number was right. A numeral followed by its
// unit cannot be mistaken for another numeral, and it says what the number
// means: minutes of walking.
//
// The second half is about labels that state a change. "دقيقتان أكثر" next to
// the total ٧ makes the reader do the arithmetic, so a title that says more or
// extra has to say more than what.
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

/// A number and nothing else in front of the separator.
final _bareNumber = RegExp(r'^[0-9٠-٩]+ · ');

/// Arabic: Arabic-Indic digits, then the unit word, then the separator.
final _arRow = RegExp(r'^[٠-٩]+ (دقيقة|دقائق) · \S');

/// English: the same shape in the English table.
final _enRow = RegExp(r'^[0-9]+ min · \S');

void main() {
  planTitlesTest();

  test('every plan row carries its unit, in both languages', () {
    final ar = Strings('ar');
    final en = Strings('en');
    final raw = jsonDecode(File('assets/plan/plans.json').readAsStringSync())
        as Map<String, dynamic>;
    var rows = 0;
    for (final level in raw['levels'] as List) {
      for (final week in (level as Map<String, dynamic>)['weeks'] as List) {
        for (final day
            in (week as Map<String, dynamic>)['days'] as List) {
          final d = day as Map<String, dynamic>;
          final minutes = d['min'] as int;
          final arRow = ar.planRow(minutes, d['titleAr'] as String);
          final enRow = en.planRow(minutes, d['titleEn'] as String);
          rows++;
          expect(_bareNumber.hasMatch(arRow), isFalse,
              reason: 'a row still shows a bare number: $arRow');
          expect(_bareNumber.hasMatch(enRow), isFalse,
              reason: 'a row still shows a bare number: $enRow');
          expect(_arRow.hasMatch(arRow), isTrue,
              reason: 'row has no Arabic unit: $arRow');
          expect(_enRow.hasMatch(enRow), isTrue,
              reason: 'row has no English unit: $enRow');
        }
      }
    }
    expect(rows, 66, reason: 'the plans hold 66 walks');
  });

  test('a title that states a change says what it changed from', () {
    final raw = jsonDecode(File('assets/plan/plans.json').readAsStringSync())
        as Map<String, dynamic>;
    var deltas = 0;
    for (final level in raw['levels'] as List) {
      for (final week in (level as Map<String, dynamic>)['weeks'] as List) {
        for (final day
            in (week as Map<String, dynamic>)['days'] as List) {
          final d = day as Map<String, dynamic>;
          final ar = d['titleAr'] as String;
          if (!ar.contains('أكثر') && !ar.contains('إضافي')) continue;
          deltas++;
          expect(ar.contains(' من ') || ar.contains(' على '), isTrue,
              reason: 'the title states a change without its reference: $ar');
        }
      }
    }
    expect(deltas, greaterThan(0),
        reason: 'no delta titles found, the guard is not looking at the data');
  });

  test('the minute word follows Arabic counting', () {
    final ar = Strings('ar');
    expect(ar.minutes(1), 'دقيقة واحدة');
    expect(ar.minutes(2), 'دقيقتان');
    expect(ar.minutes(5), '٥ دقائق');
    expect(ar.minutes(10), '١٠ دقائق');
    expect(ar.minutes(11), '١١ دقيقة');
    expect(ar.minutes(25), '٢٥ دقيقة');
  });

  testWidgets('the plan screen shows the unit on every row', (t) async {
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

    // The walk rows are the list tiles; the summary paragraph above them also
    // uses the separator but it is not a row.
    final rows = t
        .widgetList<Text>(find.descendant(
            of: find.byType(ListTile), matching: find.byType(Text)))
        .map((w) => w.data ?? '')
        .where((d) => d.contains(' · '))
        .toList();
    expect(rows, isNotEmpty,
        reason: 'the plan screen opened but showed no walk rows');
    for (final row in rows) {
      expect(_bareNumber.hasMatch(row), isFalse,
          reason: 'a row on the plan screen shows a bare number: $row');
      expect(_arRow.hasMatch(row), isTrue,
          reason: 'a row on the plan screen has no unit: $row');
    }
  });
}

// A row already states the length with its unit, so a title that only restates
// the length says nothing twice. ١٥ دقيقة · خمس عشرة دقيقة was the frame that
// showed it: the label was dead weight from the day the unit moved in front.
const _numberWords = [
  'إحدى', 'اثنتا', 'اثنتي', 'ثلاث', 'أربع', 'خمس', 'ست', 'سبع', 'ثماني',
  'تسع', 'عشر', 'عشرة', 'عشرون', 'ثلاثون', 'أربعون', 'خمسون', 'واحدة',
];
const _unitWords = ['دقيقة', 'دقائق', 'دقيقتان'];
const _connectors = ['و', 'من', 'إلى'];

const _englishNumbers = {
  'ten', 'twelve', 'fifteen', 'eighteen', 'twenty', 'twenty-five',
  'thirty', 'thirty-five', 'forty', 'twenty five',
};

bool _onlyRestatesLength(String ar, String en) {
  var rest = ar.replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  for (final w in [..._numberWords, ..._unitWords, ..._connectors]) {
    rest = rest.replaceAll(w, '');
  }
  rest = rest.replaceAll(RegExp(r'\s+'), '');
  final arabic = rest.length < 3;
  final english = _englishNumbers.contains(en.trim().toLowerCase());
  return arabic || english;
}

void planTitlesTest() {
  test('no title only restates the length the row already states', () {
    final raw = jsonDecode(File('assets/plan/plans.json').readAsStringSync())
        as Map<String, dynamic>;
    final offenders = <String>[];
    var seen = 0;
    for (final level in raw['levels'] as List) {
      for (final week in (level as Map<String, dynamic>)['weeks'] as List) {
        for (final day in (week as Map<String, dynamic>)['days'] as List) {
          final d = day as Map<String, dynamic>;
          seen++;
          if (_onlyRestatesLength(
              d['titleAr'] as String, d['titleEn'] as String)) {
            offenders.add('${d['min']} min: ${d['titleAr']} / ${d['titleEn']}');
          }
        }
      }
    }
    expect(seen, 66);
    expect(offenders, isEmpty,
        reason: 'these titles repeat the row length instead of naming the '
            'walk:\n${offenders.join('\n')}');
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
