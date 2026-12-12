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

PlanLevel? levelById(List<PlanLevel> levels, String id) {
  for (final l in levels) {
    if (l.id == id) return l;
  }
  return null;
}
