import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/fullscreen_ads.dart';
import '../../core/billing/billing.dart';
import '../../core/billing/gating.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/locked_day.dart';
import '../../core/widgets/walk_history.dart';
import '../../core/widgets/walk_scene.dart';
import '../walk/walk_page.dart';

/// Today: one lively card, one clear action. Sun, hills and a winding path
/// replace the old empty dial; the rewarded day is offered up front, before
/// the free days run out.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _indoor = false;
  bool _missedDismissed = false;

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final plans = ref.watch(plansProvider);
    final progress = ref.watch(walkProvider);
    final billing = ref.watch(billingProvider);
    return Scaffold(
      body: SafeArea(
        child: plans.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(child: Text(context.tr('retry'))),
          data: (levels) {
            final level = levelById(levels, progress.levelId);
            if (level == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: FilledButton(
                    onPressed: () => context.go('/levels'),
                    child: Text(context.tr('chooseLevelTitle')),
                  ),
                ),
              );
            }
            final slots = level.slots;
            if (progress.nextSlot >= slots.length) {
              return const _PlanDone();
            }
            final slot = slots[progress.nextSlot];
            final unlocked = unlockedDaysFor(
              level,
              pro: billing.pro,
              rewardedExtra: progress.rewardedExtra[level.id] ?? 0,
            );
            final lockedCount = level.totalDays - unlocked;
            if (progress.nextSlot >= unlocked) {
              // Fail-closed on the home entry too: a locked day shows the
              // offer, never the walk itself.
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  const WalkScene(height: 170),
                  const SizedBox(height: 18),
                  Text(context.tr('lockedTitle'),
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(context.tr('lockedBody'),
                      style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text(
                    freeLockedLabel(context,
                        total: level.totalDays, unlocked: unlocked),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const SizedBox(height: 20),
                  LockedDayActions(levelId: level.id),
                ],
              );
            }
            final missedDays = progress.daysSinceLast(DateTime.now());
            final showMissed =
                !_missedDismissed && progress.nextSlot > 0 && missedDays >= 7;
            if (showMissed) {
              return _MissedCard(
                days: missedDays,
                onPickUp: () => setState(() => _missedDismissed = true),
                onStepBack: () async {
                  final back = level.weeks.first.days.length;
                  await ref
                      .read(walkProvider.notifier)
                      .resumeAt(progress.nextSlot - back);
                  if (mounted) setState(() => _missedDismissed = true);
                },
              );
            }
            final done = progress.doneDates.length;
            final frac = slots.isEmpty ? 0.0 : (done / slots.length).clamp(0.0, 1.0);
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('todayKicker'),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    _Pill(
                      label:
                          '${Strings.of(context).weekTitle(slot.week.number)} · '
                          '${context.tr('walkN', {'d': '${progress.nextSlot + 1}'})}',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  freeLockedLabel(context,
                      total: level.totalDays, unlocked: unlocked),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                const SizedBox(height: 14),
                // The hero: a living scene with today's minutes on it.
                Stack(
                  children: [
                    const WalkScene(height: 230),
                    PositionedDirectional(
                      start: 18,
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.38),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              Strings.of(context).d('${slot.day.minutes}'),
                              key: const ValueKey('hero-minutes'),
                              style: const TextStyle(
                                fontSize: 54,
                                height: 1,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              Strings.of(context).minutesUnit(slot.day.minutes),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: 14,
                      bottom: 14,
                      child: _Pill(
                        label: slot.day.pace == 'easy'
                            ? context.tr('paceEasy')
                            : context.tr('paceSteady'),
                        onScene: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  trData(context, slot.day.title(code)),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  trData(
                    context,
                    _indoor ? slot.day.indoor(code) : slot.day.outdoor(code),
                  ),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                // Animated progress along the path.
                Row(
                  children: [
                    const Icon(Icons.directions_walk, color: AppColors.coral),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: frac),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, _) => LinearProgressIndicator(
                            value: v,
                            minHeight: 12,
                            backgroundColor:
                                AppColors.coral.withValues(alpha: 0.18),
                            valueColor:
                                const AlwaysStoppedAnimation(AppColors.coral),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.flag, color: AppColors.greenSoft),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('todayProgress',
                      {'done': '$done', 'total': '${slots.length}'}),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 18),
                WalkHistoryStrip(doneDates: progress.doneDates),
                const SizedBox(height: 20),
                // One primary action, gently pulsing.
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.985, end: 1.0),
                  duration: const Duration(milliseconds: 1400),
                  curve: Curves.easeInOut,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: FilledButton.icon(
                    onPressed: () => _start(slot, code),
                    icon: const Icon(Icons.play_arrow_rounded, size: 28),
                    label: Text(context.tr('startWalk')),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _indoor = !_indoor),
                  icon: Icon(_indoor ? Icons.wb_sunny_outlined : Icons.home_outlined),
                  label: Text(
                    _indoor ? context.tr('outdoorTitle') : context.tr('cantGoOut'),
                  ),
                ),
                if (!billing.pro && lockedCount > 0) ...[
                  const SizedBox(height: 20),
                  RewardedEntryCard(levelId: level.id),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _start(PlanSlot slot, String code) async {
    final done = await context.push<int>(
      '/walk',
      extra: WalkArgs(
        minutes: slot.day.minutes,
        title: trData(context, slot.day.title(code)),
        levelId: ref.read(walkProvider).levelId,
        slotIndex: ref.read(walkProvider).nextSlot,
      ),
    );
    if (done == null || !mounted) return;
    await ref.read(walkProvider.notifier).finishWalk(done, DateTime.now());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        content: Text(context.tr('doneTodayBody')),
      ),
    );
    // A natural break, frequency-capped inside; never for pro.
    FullscreenAds.maybeShowInterstitial();
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.onScene = false});
  final String label;
  final bool onScene;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: onScene
            ? Colors.black.withValues(alpha: 0.38)
            : (dark ? Colors.white : AppColors.green).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: onScene ? Colors.white : null,
            ),
      ),
    );
  }
}

class _MissedCard extends StatelessWidget {
  const _MissedCard({
    required this.days,
    required this.onPickUp,
    required this.onStepBack,
  });

  final int days;
  final VoidCallback onPickUp;
  final VoidCallback onStepBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const WalkScene(height: 190),
        const SizedBox(height: 20),
        Text(
          context.tr('missedTitle'),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Text(
          context.tr('missedBody', {'n': '$days'}),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: onPickUp, child: Text(context.tr('pickUp'))),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: onStepBack,
          child: Text(context.tr('stepBack')),
        ),
      ],
    );
  }
}

class _PlanDone extends StatelessWidget {
  const _PlanDone();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const WalkScene(height: 210),
        const SizedBox(height: 20),
        Text(
          context.tr('planDoneTitle'),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('planDoneBody'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => context.go('/levels'),
          child: Text(context.tr('chooseAnotherLevel')),
        ),
      ],
    );
  }
}
