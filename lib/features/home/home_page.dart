import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';
import '../walk/walk_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _indoor = false;
  bool _missedDismissed = false;
  bool _paywallScheduled = false;

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final plans = ref.watch(plansProvider);
    final progress = ref.watch(walkProvider);
    final billing = ref.watch(billingProvider);

    // The unlock is offered after value, never on open: two walks finished,
    // and only when billing is actually configured for this build.
    if (billing.gating &&
        !progress.paywallShown &&
        progress.doneDates.length >= 2 &&
        !_paywallScheduled) {
      _paywallScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final router = GoRouter.of(context);
        await ref.read(walkProvider.notifier).markPaywallShown();
        router.push('/paywall',
            extra: const PaywallArgs(source: 'after_first_walks'));
      });
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('appName'))),
      body: plans.when(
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
          final missedDays = progress.daysSinceLast(DateTime.now());
          final showMissed =
              !_missedDismissed && progress.nextSlot > 0 && missedDays >= 7;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              if (showMissed)
                _MissedCard(
                  days: missedDays,
                  onPickUp: () => setState(() => _missedDismissed = true),
                  onStepBack: () async {
                    final back = level.weeks.first.days.length;
                    await ref
                        .read(walkProvider.notifier)
                        .resumeAt(progress.nextSlot - back);
                    if (mounted) setState(() => _missedDismissed = true);
                  },
                )
              else
                _TodayCard(
                  level: level,
                  slot: slot,
                  slotNumber: progress.nextSlot + 1,
                  code: code,
                  indoor: _indoor,
                  onToggleIndoor: () => setState(() => _indoor = !_indoor),
                  onStart: () => _start(slot, code),
                ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.go('/plan'),
                child: Text(context.tr('seePlan')),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _start(PlanSlot slot, String code) async {
    final done = await context.push<int>(
      '/walk',
      extra: WalkArgs(
        minutes: slot.day.minutes,
        title: slot.day.title(code),
      ),
    );
    if (done == null || !mounted) return;
    await ref.read(walkProvider.notifier).finishWalk(done, DateTime.now());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),
      content: Text(context.tr('doneTodayBody')),
    ));
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.level,
    required this.slot,
    required this.slotNumber,
    required this.code,
    required this.indoor,
    required this.onToggleIndoor,
    required this.onStart,
  });

  final PlanLevel level;
  final PlanSlot slot;
  final int slotNumber;
  final String code;
  final bool indoor;
  final VoidCallback onToggleIndoor;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = slot.day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.tr('todayKicker'),
            style: theme.textTheme.labelLarge
                ?.copyWith(color: theme.colorScheme.primary)),
        const SizedBox(height: 6),
        Text(
          context.tr('weekDay', {
            'w': '${slot.week.number}',
            'd': '$slotNumber',
          }),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Text(
          Strings.of(context).minutes(day.minutes),
          style: theme.textTheme.displayMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(
          day.pace == 'easy'
              ? context.tr('paceEasy')
              : context.tr('paceSteady'),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(day.title(code),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('whyTitle'),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.primary)),
                const SizedBox(height: 6),
                Text(day.why(code), style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(indoor ? Icons.home_outlined : Icons.park_outlined,
                        size: 20, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      indoor
                          ? context.tr('indoorTitle')
                          : context.tr('outdoorTitle'),
                      style: theme.textTheme.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(indoor ? day.indoor(code) : day.outdoor(code),
                    style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onStart,
          child: Text(context.tr('startWalk')),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: onToggleIndoor,
          child: Text(
              indoor ? context.tr('outdoorTitle') : context.tr('cantGoOut')),
        ),
      ],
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Icon(Icons.waving_hand_outlined,
            size: 40, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(context.tr('missedTitle'),
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(context.tr('missedBody', {'n': '$days'}),
            style: theme.textTheme.bodyLarge),
        const SizedBox(height: 20),
        FilledButton(onPressed: onPickUp, child: Text(context.tr('pickUp'))),
        const SizedBox(height: 8),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.emoji_events_outlined,
                size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(context.tr('planDoneTitle'),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(context.tr('planDoneBody'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge),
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
