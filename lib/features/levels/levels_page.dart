import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/billing/gating.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/locked_day.dart';
import '../../core/widgets/walk_scene.dart';

class LevelsPage extends ConsumerWidget {
  const LevelsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final plans = ref.watch(plansProvider);
    final billing = ref.watch(billingProvider);
    final progress = ref.watch(walkProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('chooseLevelTitle'))),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (levels) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const WalkScene(height: 150),
            const SizedBox(height: 18),
            Text(context.tr('chooseLevelSub'),
                style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 20),
            for (final PlanLevel level in levels)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      // Every plan can be started: the first 35% of its
                      // days are free, the rest are locked day by day.
                      await ref.read(walkProvider.notifier).chooseLevel(level.id);
                      if (!context.mounted) return;
                      final accepted =
                          ref.read(walkProvider).disclaimerAccepted;
                      context.go(accepted ? '/home' : '/disclaimer');
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  trData(context, level.name(code)),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (!billing.pro)
                                Icon(Icons.lock_outline,
                                    size: 20,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(trData(context, level.summary(code)),
                              style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 10),
                          Text(
                            Strings.of(context)
                                .planMeta(level.weeks.length, level.totalDays),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            freeLockedLabel(
                              context,
                              total: level.totalDays,
                              unlocked: unlockedDaysFor(
                                level,
                                pro: billing.pro,
                                rewardedExtra:
                                    progress.rewardedExtra[level.id] ?? 0,
                              ),
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
