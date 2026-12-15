import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final prefsProvider = Provider<SharedPreferences>(
    (_) => throw UnimplementedError('override in main()'));

/// Everything the app remembers about the walker. Progress is a position in
/// the chosen plan, never a streak: a missed week never resets the plan.
class WalkProgress {
  const WalkProgress({
    this.themeCode = 'system',
    this.localeCode = 'system',
    this.onboarded = false,
    this.disclaimerAccepted = false,
    this.levelId = '',
    this.nextSlot = 0,
    this.lastDoneAt = '',
    this.doneDates = const <String>[],
    this.totalMinutes = 0,
    this.paywallShown = false,
    this.rewardedExtra = const <String, int>{},
  });

  final String themeCode; // system | light | dark
  final String localeCode; // system | en | ar
  final bool onboarded;
  final bool disclaimerAccepted;
  final String levelId;
  final int nextSlot;
  final String lastDoneAt; // yyyy-MM-dd
  final List<String> doneDates;
  final int totalMinutes;

  /// The one post-onboarding paywall has been shown. It is shown once,
  /// never during onboarding and never to subscribers.
  final bool paywallShown;

  /// Extra days opened by rewarded ads, per plan id. One ad, one day.
  final Map<String, int> rewardedExtra;

  bool get hasPlan => levelId.isNotEmpty;

  /// Whole days since the last finished walk, or -1 when nothing is done yet.
  int daysSinceLast(DateTime now) {
    if (lastDoneAt.isEmpty) return -1;
    final last = DateTime.tryParse(lastDoneAt);
    if (last == null) return -1;
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(last.year, last.month, last.day);
    return a.difference(b).inDays;
  }

  WalkProgress copyWith({
    String? themeCode,
    String? localeCode,
    bool? onboarded,
    bool? disclaimerAccepted,
    String? levelId,
    int? nextSlot,
    String? lastDoneAt,
    List<String>? doneDates,
    int? totalMinutes,
    bool? paywallShown,
    Map<String, int>? rewardedExtra,
  }) =>
      WalkProgress(
        themeCode: themeCode ?? this.themeCode,
        localeCode: localeCode ?? this.localeCode,
        onboarded: onboarded ?? this.onboarded,
        disclaimerAccepted: disclaimerAccepted ?? this.disclaimerAccepted,
        levelId: levelId ?? this.levelId,
        nextSlot: nextSlot ?? this.nextSlot,
        lastDoneAt: lastDoneAt ?? this.lastDoneAt,
        doneDates: doneDates ?? this.doneDates,
        totalMinutes: totalMinutes ?? this.totalMinutes,
        paywallShown: paywallShown ?? this.paywallShown,
        rewardedExtra: rewardedExtra ?? this.rewardedExtra,
      );

  Map<String, dynamic> toJson() => {
        'themeCode': themeCode,
        'localeCode': localeCode,
        'onboarded': onboarded,
        'disclaimerAccepted': disclaimerAccepted,
        'levelId': levelId,
        'nextSlot': nextSlot,
        'lastDoneAt': lastDoneAt,
        'doneDates': doneDates,
        'totalMinutes': totalMinutes,
        'paywallShown': paywallShown,
        'rewardedExtra': rewardedExtra,
      };

  static WalkProgress fromJson(Map<String, dynamic> j) => WalkProgress(
        themeCode: j['themeCode'] as String? ?? 'system',
        localeCode: j['localeCode'] as String? ?? 'system',
        onboarded: j['onboarded'] as bool? ?? false,
        disclaimerAccepted: j['disclaimerAccepted'] as bool? ?? false,
        levelId: j['levelId'] as String? ?? '',
        nextSlot: j['nextSlot'] as int? ?? 0,
        lastDoneAt: j['lastDoneAt'] as String? ?? '',
        doneDates: (j['doneDates'] as List? ?? const []).cast<String>(),
        totalMinutes: j['totalMinutes'] as int? ?? 0,
        paywallShown: j['paywallShown'] as bool? ?? false,
        rewardedExtra: ((j['rewardedExtra'] as Map?) ?? const {})
            .map((k, v) => MapEntry('$k', (v as num).toInt())),
      );
}

class WalkNotifier extends Notifier<WalkProgress> {
  static const _key = 'walkingplan_progress_v1';

  @override
  WalkProgress build() {
    final prefs = ref.watch(prefsProvider);
    final raw = prefs.getString(_key);
    if (raw == null) return const WalkProgress();
    try {
      return WalkProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const WalkProgress();
    }
  }

  Future<void> _save() async {
    await ref.read(prefsProvider).setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> setTheme(String code) async {
    state = state.copyWith(themeCode: code);
    await _save();
  }

  Future<void> setLocale(String code) async {
    state = state.copyWith(localeCode: code);
    await _save();
  }

  Future<void> setOnboarded() async {
    state = state.copyWith(onboarded: true);
    await _save();
  }

  Future<void> acceptDisclaimer() async {
    state = state.copyWith(disclaimerAccepted: true);
    await _save();
  }

  /// Choosing a level starts that plan at its first walk.
  Future<void> chooseLevel(String id) async {
    state = state.copyWith(levelId: id, nextSlot: 0);
    await _save();
  }

  Future<void> finishWalk(int minutes, DateTime now) async {
    final day = _dayKey(now);
    final dates = List<String>.from(state.doneDates);
    if (!dates.contains(day)) dates.add(day);
    state = state.copyWith(
      nextSlot: state.nextSlot + 1,
      lastDoneAt: day,
      doneDates: dates,
      totalMinutes: state.totalMinutes + minutes,
    );
    await _save();
  }

  /// Picking up again: continue at [slot] instead of restarting the plan.
  Future<void> resumeAt(int slot) async {
    state = state.copyWith(nextSlot: slot < 0 ? 0 : slot);
    await _save();
  }

  Future<void> markPaywallShown() async {
    state = state.copyWith(paywallShown: true);
    await _save();
  }

  /// A rewarded ad earned: open one more day in [levelId].
  Future<void> addRewardedDay(String levelId) async {
    final next = Map<String, int>.from(state.rewardedExtra);
    next[levelId] = (next[levelId] ?? 0) + 1;
    state = state.copyWith(rewardedExtra: next);
    await _save();
  }

  int rewardedExtraFor(String levelId) => state.rewardedExtra[levelId] ?? 0;

  Future<void> resetAll() async {
    // Earned rewarded days and the once-only paywall flag survive a reset:
    // resetting progress must not re-show the paywall or take back days
    // the user already watched an ad for.
    state = WalkProgress(
      paywallShown: state.paywallShown,
      rewardedExtra: state.rewardedExtra,
    );
    await _save();
  }

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

final walkProvider =
    NotifierProvider<WalkNotifier, WalkProgress>(WalkNotifier.new);
