import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ads/rewarded_ad.dart';
import '../l10n/strings.dart';
import '../state/app_state.dart';

/// The locked-day offer, shared by home, the plan list and the walk route
/// so every entry point offers the same two ways forward: a rewarded ad
/// opens one more day in this plan, or the one-time unlock opens all.
class LockedDayActions extends ConsumerStatefulWidget {
  const LockedDayActions({super.key, required this.levelId});
  final String levelId;

  @override
  ConsumerState<LockedDayActions> createState() => _LockedDayActionsState();
}

class _LockedDayActionsState extends ConsumerState<LockedDayActions> {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: _busy ? null : _watchAd,
          icon: const Icon(Icons.play_circle_outline),
          label: Text(context.tr('watchAdUnlockDay')),
        ),
        const SizedBox(height: 8),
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
