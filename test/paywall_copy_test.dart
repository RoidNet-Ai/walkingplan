// The paywall names the two longer plans by their length in weeks. Those
// lengths live in assets/plan/plans.json, and copy that repeats a number from
// data is the kind of thing that goes quietly stale: the sentence is true the
// day it is written and false the day a plan grows a week.
//
// So the sentence carries no number of its own. It takes the lengths from the
// plan bank at build time, and this test fails if the two ever disagree.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/data/plans.dart';
import 'package:walkingplan/core/l10n/digits.dart';
import 'package:walkingplan/core/l10n/strings.dart';
import 'package:walkingplan/core/models/plan.dart';

void main() {
  final j = jsonDecode(File('assets/plan/plans.json').readAsStringSync())
      as Map<String, dynamic>;
  final levels = (j['levels'] as List)
      .map((e) => PlanLevel.fromJson(e as Map<String, dynamic>))
      .toList();

  test('the paywall sentence carries no hard-coded plan length', () {
    for (final code in ['en', 'ar']) {
      final raw = Strings(code).t('paywallSub');
      // Nothing may be baked in: the sentence is a template until it is given
      // the lengths, and the placeholders are the only numbers in it.
      expect(raw.contains('{a}') && raw.contains('{b}'), isTrue,
          reason: '$code: the sentence no longer takes its lengths from the bank');
    }
  });

  test('the paywall sentence names the lengths the plan bank holds', () {
    final paid = paidPlanWeeks(levels);
    expect(paid.length, 2, reason: 'the unlock covers exactly two plans');
    for (final code in ['en', 'ar']) {
      final rendered = Strings(code)
          .t('paywallSub', {'a': '${paid.first}', 'b': '${paid.last}'});
      expect(rendered.contains('{'), isFalse, reason: '$code: $rendered');
      // The rendered sentence must show the real numbers, in the digits that
      // language reads: Latin in English, Arabic-Indic in Arabic.
      final want = code == 'ar'
          ? [arabicDigits('${paid.first}'), arabicDigits('${paid.last}')]
          : ['${paid.first}', '${paid.last}'];
      for (final n in want) {
        expect(rendered.contains(n), isTrue,
            reason: '$code: "$n" missing from "$rendered"');
      }
    }
  });

  test('a change to a plan length changes the sentence with it', () {
    // Guard the guard: prove the sentence really follows the data rather than
    // happening to match it today.
    final paid = paidPlanWeeks(levels);
    final shifted = [
      for (final l in levels)
        if (l.id == 'zero') l else _withWeeks(l, l.weeks.length + 1),
    ];
    final rendered = Strings('en').t('paywallSub', {
      'a': '${paidPlanWeeks(shifted).first}',
      'b': '${paidPlanWeeks(shifted).last}',
    });
    expect(rendered.contains('${paid.first + 1}'), isTrue, reason: rendered);
    expect(rendered.contains('${paid.last + 1}'), isTrue, reason: rendered);
  });
}

/// The same level with its weeks padded by one empty week. Only the count
/// matters to this test, not the contents.
PlanLevel _withWeeks(PlanLevel l, int n) => PlanLevel(
      id: l.id,
      nameEn: l.nameEn,
      nameAr: l.nameAr,
      summaryEn: l.summaryEn,
      summaryAr: l.summaryAr,
      weeks: [
        for (var i = 0; i < n; i++)
          PlanWeek(number: i + 1, focusEn: '', focusAr: '', days: const []),
      ],
    );
