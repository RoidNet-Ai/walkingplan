import 'dart:math' as math;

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
import '../walk/walk_page.dart';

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
            if (progress.nextSlot >= unlocked) {
              // Fail-closed on the home entry too: a locked day shows the
              // offer, never the walk itself.
              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                children: [
                  Icon(Icons.lock_outline,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(context.tr('lockedTitle'),
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(context.tr('lockedBody'),
                      style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text(
                    freeLockedLabel(context,
                        total: level.totalDays, unlocked: unlocked),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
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
            final kicker = Row(
              children: [
                // Flexible, so a long title or a large system font shrinks
                // the words instead of pushing the pill off the screen.
                Expanded(
                  child: Text(
                    context.tr('todayKicker'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                _Pill(
                  label:
                      '${Strings.of(context).weekTitle(slot.week.number)} · '
                      '${context.tr('walkN', {'d': '${progress.nextSlot + 1}'})}',
                ),
              ],
            );
            final dial = Center(
              child: _Dial(
                minutes: slot.day.minutes,
                done: progress.doneDates.length,
                total: slots.length,
                pace: slot.day.pace == 'easy'
                    ? context.tr('paceEasy')
                    : context.tr('paceSteady'),
              ),
            );
            final title = Center(
              child: Text(
                trData(context, slot.day.title(code)),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            );
            final body = Center(
              child: Text(
                trData(
                  context,
                  _indoor ? slot.day.indoor(code) : slot.day.outdoor(code),
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            );
            final start = FilledButton(
              onPressed: () => _start(slot, code),
              child: Text(context.tr('startWalk')),
            );
            final toggle = TextButton(
              onPressed: () => setState(() => _indoor = !_indoor),
              child: Text(
                _indoor ? context.tr('outdoorTitle') : context.tr('cantGoOut'),
              ),
            );
            return LayoutBuilder(
              builder: (context, box) {
                // A phone turned sideways has less height than the dial wants,
                // and so does a small phone with the two-week strip on it. There
                // the page scrolls rather than clipping, because a screen that
                // will not lay out in landscape is the complaint people leave one
                // star for.
                if (box.maxHeight < 660) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        kicker,
                        const SizedBox(height: 6),
                        Text(freeLockedLabel(context,
                            total: level.totalDays, unlocked: unlocked)),
                        const SizedBox(height: 14),
                        dial,
                        const SizedBox(height: 14),
                        title,
                        const SizedBox(height: 8),
                        body,
                        const SizedBox(height: 14),
                        WalkHistoryStrip(doneDates: progress.doneDates),
                        const SizedBox(height: 14),
                        start,
                        const SizedBox(height: 4),
                        toggle,
                      ],
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      kicker,
                      const SizedBox(height: 6),
                      Text(freeLockedLabel(context,
                          total: level.totalDays, unlocked: unlocked)),
                      const Spacer(),
                      _Dial(
                        minutes: slot.day.minutes,
                        done: progress.doneDates.length,
                        total: slots.length,
                        pace: slot.day.pace == 'easy'
                            ? context.tr('paceEasy')
                            : context.tr('paceSteady'),
                        maxSize: box.maxHeight * 0.30,
                      ),
                      const SizedBox(height: 22),
                      title,
                      const SizedBox(height: 10),
                      body,
                      const Spacer(),
                      WalkHistoryStrip(doneDates: progress.doneDates),
                      const SizedBox(height: 18),
                      start,
                      const SizedBox(height: 6),
                      toggle,
                    ],
                  ),
                );
              },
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

/// Today's walk as one dial: the minutes in the middle, the plan's progress
/// as the ring around them.
class _Dial extends StatelessWidget {
  const _Dial({
    required this.minutes,
    required this.done,
    required this.total,
    required this.pace,
    this.maxSize,
  });

  final int minutes;
  final int done;
  final int total;
  final String pace;

  /// A short screen gives the dial less room rather than letting the column
  /// overflow: the two-week strip added height the dial used to take.
  final double? maxSize;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final size = math.min(
      math.min(
        MediaQuery.sizeOf(context).width * 0.82,
        math.min(330.0, maxSize ?? 330.0),
      ),
      MediaQuery.sizeOf(context).height * 0.40,
    );
    final progress = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DialPainter(
          progress: progress,
          track: (dark ? Colors.white : AppColors.green).withValues(
            alpha: 0.14,
          ),
          ring: AppColors.coral,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                Strings.of(context).d('$minutes'),
                style: TextStyle(
                  fontSize: size * 0.42,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: dark ? AppColors.cream : AppColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                Strings.of(context).minutesUnit(minutes),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: dark ? AppColors.coralSoft : AppColors.coral,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                pace,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: (dark ? AppColors.cream : AppColors.ink).withValues(
                    alpha: 0.7,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.progress,
    required this.track,
    required this.ring,
  });
  final double progress;
  final Color track;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.055;
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.width - stroke) / 2;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);
    if (progress <= 0) return;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = ring;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.progress != progress || old.track != track || old.ring != ring;
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: (dark ? Colors.white : AppColors.green).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelLarge),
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
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.waving_hand_outlined,
            size: 44,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('missedTitle'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr('missedBody', {'n': '$days'}),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: onPickUp, child: Text(context.tr('pickUp'))),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: onStepBack,
            child: Text(context.tr('stepBack')),
          ),
        ],
      ),
    );
  }
}

class _PlanDone extends StatelessWidget {
  const _PlanDone();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.emoji_events_outlined,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('planDoneTitle'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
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
        ),
      ),
    );
  }
}
