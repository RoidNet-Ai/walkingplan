import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/plan.dart';

/// Loads the bundled plan bank once and exposes it to the whole app.
final plansProvider = FutureProvider<List<PlanLevel>>((ref) async {
  final raw = await rootBundle.loadString('assets/plan/plans.json');
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return (j['levels'] as List)
      .map((e) => PlanLevel.fromJson(e as Map<String, dynamic>))
      .toList();
});

/// The lengths, in weeks, of the plans behind the one-time unlock, in the
/// order the plan bank lists them. Copy that names those lengths reads them
/// from here so a change to the bank cannot leave the sentence saying 6 and 4
/// when the bank says something else.
List<int> paidPlanWeeks(List<PlanLevel> levels) => [
      for (final l in levels)
        if (l.id != 'zero') l.weeks.length,
    ];

PlanLevel? levelById(List<PlanLevel> levels, String id) {
  for (final l in levels) {
    if (l.id == id) return l;
  }
  return null;
}
