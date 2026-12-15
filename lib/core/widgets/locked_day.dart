import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ads/rewarded_ad.dart';
import '../l10n/strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// The rewarded entry, visible BEFORE the free days run out (home, plan
/// list) and on locked days. Explicit loading and failure states; a failed
/// or dismissed ad unlocks nothing.
class RewardedDayButton extends ConsumerStatefulWidget {
  const RewardedDayButton({super.key, required this.levelId});
  final String levelId;

  @override
  ConsumerState<RewardedDayButton> createState() => _RewardedDayButtonState();
}

class _RewardedDayButtonState extends ConsumerState<RewardedDayButton> {
  bool _busy = false;

  Future<void> _watchAd() async {
    if (_busy) return;
    setState(() => _busy = true);
    final earned = await ref.read(rewardedAdRunnerProvider)();
    if (!mounted) return;
    if (earned) {
      await ref.read(walkProvider.notifier).addRewardedDay(widget.levelId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('dayUnlocked'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('adNotAvailable'))),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: _busy ? null : _watchAd,
      icon: _busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : const Icon(Icons.play_circle_fill),
      label: Text(_busy ? context.tr('adLoading') : context.tr('watchAdUnlockDay')),
    );
  }
}

/// A bright card that offers the rewarded day up front, so the free path
/// forward is visible long before the locked wall.
class RewardedEntryCard extends StatelessWidget {
  const RewardedEntryCard({super.key, required this.levelId});
  final String levelId;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: dark
              ? const [Color(0xFF1D5C3D), Color(0xFF14432E)]
              : const [Color(0xFFFFE3B3), Color(0xFFFFF6EE)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.card_giftcard, color: AppColors.coral, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr('rewardedEntryTitle'),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(context.tr('rewardedEntryBody'),
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 14),
          RewardedDayButton(levelId: levelId),
        ],
      ),
    );
  }
}

/// The locked-day offer, shared by home, the plan list and the walk route
/// so every entry point offers the same two ways forward: a rewarded ad
/// opens one more day in this plan, or the one-time unlock opens all.
class LockedDayActions extends StatelessWidget {
  const LockedDayActions({super.key, required this.levelId});
  final String levelId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RewardedDayButton(levelId: levelId),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => context.push('/paywall'),
          icon: const Icon(Icons.lock_open_outlined),
          label: Text(context.tr('unlockCta')),
        ),
      ],
    );
  }
}

/// Free/locked counts for one plan, always visible so the free start is
/// obvious and no screen is dominated by locks without numbers.
String freeLockedLabel(
  BuildContext context, {
  required int total,
  required int unlocked,
}) {
  if (unlocked >= total) {
    return context.tr('allUnlocked', {'n': '$total'});
  }
  return context.tr('freeLockedCount', {
    'free': '$unlocked',
    'locked': '${total - unlocked}',
  });
}
