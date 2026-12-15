import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/native_ad_card.dart';
import '../../core/billing/billing.dart';
import '../../core/billing/gating.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/plan.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/locked_day.dart';
import '../../core/widgets/walk_scene.dart';

/// The plan as a path of days: numbered stops, free days bright, locked
/// days clearly marked with counts, a rewarded entry up front and one
/// labelled native ad in the list.
class PlanPage extends ConsumerWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final plans = ref.watch(plansProvider);
    final progress = ref.watch(walkProvider);
    final billing = ref.watch(billingProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('planTitle')),
        actions: [
          IconButton(
            tooltip: context.tr('planChangeLevel'),
            icon: const Icon(Icons.tune),
            onPressed: () => context.go('/levels'),
          ),
        ],
      ),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (levels) {
          final level = levelById(levels, progress.levelId);
          if (level == null) {
            return Center(child: Text(context.tr('chooseLevelTitle')));
          }
          var index = 0;
          final current = progress.nextSlot;
          final unlockedTotal = unlockedDaysFor(
            level,
            pro: billing.pro,
            rewardedExtra: progress.rewardedExtra[level.id] ?? 0,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const WalkScene(height: 150),
              const SizedBox(height: 16),
              Text(trData(context, level.name(code)),
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(trData(context, level.summary(code)),
                  style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 6),
              Text(
                freeLockedLabel(context,
                    total: level.totalDays, unlocked: unlockedTotal),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              if (!billing.pro && unlockedTotal < level.totalDays) ...[
                const SizedBox(height: 16),
                RewardedEntryCard(levelId: level.id),
              ],
              const SizedBox(height: 16),
              for (var wi = 0; wi < level.weeks.length; wi++) ...[
                if (wi == 1 && !billing.pro) const NativeAdCard(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.route,
                                  color: AppColors.coral, size: 26),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  Strings.of(context)
                                      .weekTitle(level.weeks[wi].number),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(trData(context, level.weeks[wi].focus(code)),
                              style: Theme.of(context).textTheme.bodyLarge),
                          const SizedBox(height: 10),
                          for (final PlanDay day in level.weeks[wi].days)
                            Builder(builder: (_) {
                              final slotIndex = index;
                              final isCurrent = slotIndex == current;
                              final isDone = slotIndex < current;
                              final unlocked = isDayUnlocked(
                                level,
                                slotIndex,
                                pro: billing.pro,
                                rewardedExtra:
                                    progress.rewardedExtra[level.id] ?? 0,
                              );
                              index++;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                minVerticalPadding: 10,
                                onTap: unlocked
                                    ? null
                                    : () => showModalBottomSheet<void>(
                                          context: context,
                                          builder: (sheetContext) => Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                20, 20, 20, 28),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Text(
                                                  sheetContext
                                                      .tr('lockedTitle'),
                                                  style: Theme.of(sheetContext)
                                                      .textTheme
                                                      .titleLarge,
                                                ),
                                                const SizedBox(height: 8),
                                                Text(sheetContext
                                                    .tr('lockedBody'),
                                                    style: Theme.of(sheetContext)
                                                        .textTheme
                                                        .bodyLarge),
                                                const SizedBox(height: 16),
                                                LockedDayActions(
                                                    levelId: level.id),
                                              ],
                                            ),
                                          ),
                                        ),
                                leading: _DayStop(
                                  number: slotIndex + 1,
                                  unlocked: unlocked,
                                  current: isCurrent,
                                  done: isDone,
                                ),
                                title: Text(
                                  Strings.of(context).planRow(day.minutes,
                                      trData(context, day.title(code))),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(
                                        fontWeight: isCurrent
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                ),
                                trailing: !unlocked
                                    ? _Tag(
                                        label: context.tr('lockedTag'),
                                        icon: Icons.lock,
                                        color: AppColors.coral)
                                    : isCurrent
                                        ? _Tag(
                                            label: context.tr('planCurrent'),
                                            icon: Icons.play_arrow_rounded,
                                            color: AppColors.greenSoft)
                                        : isDone
                                            ? _Tag(
                                                label: context.tr('pathDone'),
                                                icon: Icons.check,
                                                color: AppColors.greenSoft)
                                            : _Tag(
                                                label: context.tr('pathFree'),
                                                icon: Icons.lock_open,
                                                color: AppColors.greenSoft),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// One stop on the path: a numbered circle, bright when open.
class _DayStop extends StatelessWidget {
  const _DayStop({
    required this.number,
    required this.unlocked,
    required this.current,
    required this.done,
  });
  final int number;
  final bool unlocked;
  final bool current;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final color = !unlocked
        ? AppColors.coral.withValues(alpha: 0.55)
        : current
            ? AppColors.coral
            : AppColors.greenSoft;
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: current ? 1 : 0.18),
        border: Border.all(color: color, width: 2.5),
      ),
      child: done && unlocked
          ? Icon(Icons.check, color: color, size: 24)
          : Text(
              Strings.of(context).d('$number'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: current ? Colors.white : color,
              ),
            ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.icon, required this.color});
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 13)),
        ],
      ),
    );
  }
}
