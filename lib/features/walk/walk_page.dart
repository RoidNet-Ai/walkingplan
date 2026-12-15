import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/billing/gating.dart';
import '../../core/data/plans.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/locked_day.dart';
import 'walk_clock.dart';

class WalkArgs {
  const WalkArgs({
    required this.minutes,
    required this.title,
    this.levelId = '',
    this.slotIndex = -1,
  });
  final int minutes;
  final String title;

  /// Which plan day this is. The walk route re-checks the gate itself, so
  /// a deep link or a restored route cannot open a locked day, and the
  /// minutes/title are re-derived from the plan bank, not trusted.
  final String levelId;
  final int slotIndex;
}

/// The whole walk screen: one number, one button. It tells you when to stop.
class WalkPage extends ConsumerStatefulWidget {
  const WalkPage({super.key, required this.args});
  final WalkArgs args;

  @override
  ConsumerState<WalkPage> createState() => _WalkPageState();
}

class _WalkPageState extends ConsumerState<WalkPage> with WidgetsBindingObserver {
  Timer? _timer;
  int _elapsed = 0;
  bool _paused = false;
  bool _rang = false;

  /// When the running stretch began, and what earlier stretches banked. The
  /// elapsed time is derived from these and the wall clock, so a suspended app
  /// catches up instead of quietly losing the minutes it was asleep.
  DateTime? _runningSince;
  Duration _banked = Duration.zero;

  int _minutes = 0;
  String _title = '';
  int get _target => _minutes * 60;
  int get _remaining => (_target - _elapsed).clamp(0, _target);
  bool get _finished => _remaining == 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _runningSince = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _sync());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the background is exactly when a tick counter is short.
    if (state == AppLifecycleState.resumed) _sync();
  }

  void _sync() {
    if (!mounted) return;
    final elapsed = elapsedSeconds(
      runningSince: _runningSince,
      banked: _banked,
      now: DateTime.now(),
    );
    if (elapsed != _elapsed) setState(() => _elapsed = elapsed);
    if (_finished) {
      _timer?.cancel();
      if (!_rang) {
        _rang = true;
        HapticFeedback.mediumImpact();
      }
    }
  }

  void _togglePause() {
    final now = DateTime.now();
    if (_paused) {
      setState(() {
        _runningSince = now;
        _paused = false;
      });
      _sync();
      return;
    }
    setState(() {
      final since = _runningSince;
      if (since != null) {
        final live = now.difference(since);
        if (!live.isNegative) _banked += live;
      }
      _runningSince = null;
      _paused = true;
    });
    _sync();
  }

  String _fmt(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return Strings.of(context).d('$m:$s');
  }

  Future<void> _stopEarly() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(context.tr('walkStopAsk')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.tr('walkStopConfirm'))),
        ],
      ),
    );
    if (leave == true && mounted) {
      // The minutes already walked count (as the dialog promises), so
      // finishing early is a finished walk and a natural ad break.
      final minutes = _elapsed <= 0 ? null : (_elapsed / 60).ceil();
      Navigator.of(context).pop(minutes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Fail-closed gate on this route itself (deep link / restored route /
    // tampered args): resolve the day from the bank and check the gate.
    final levels = ref.watch(plansProvider).asData?.value;
    final billing = ref.watch(billingProvider);
    final progress = ref.watch(walkProvider);
    final level =
        levels == null ? null : levelById(levels, widget.args.levelId);
    final slotOk = level != null &&
        widget.args.slotIndex >= 0 &&
        widget.args.slotIndex < level.totalDays;
    final unlocked = slotOk &&
        isDayUnlocked(
          level,
          widget.args.slotIndex,
          pro: billing.pro,
          rewardedExtra: progress.rewardedExtra[level.id] ?? 0,
        );
    if (levels == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!unlocked) {
      _timer?.cancel();
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('lockedTitle'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          children: [
            Icon(Icons.lock_outline,
                size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(context.tr('lockedBody'),
                style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
            if (level != null) LockedDayActions(levelId: level.id),
          ],
        ),
      );
    }
    if (slotOk) {
      final day = level.slots[widget.args.slotIndex].day;
      final code = Localizations.localeOf(context).languageCode;
      _minutes = day.minutes;
      _title = trData(context, day.title(code));
    } else {
      _minutes = widget.args.minutes;
      _title = widget.args.title;
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        leading: IconButton(
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: _stopEarly,
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          // The dial and the buttons do not fit a phone turned sideways, so
          // the short viewport scrolls while the bounded one keeps its
          // spacers and centres the screen.
          final compact = box.maxHeight < 520;
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!compact) const Spacer() else const SizedBox(height: 4),
              Text(
                context.tr('walkTarget', {'n': '$_minutes'}),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: compact ? 200 : 280,
                  height: compact ? 200 : 280,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RingPainter(
                            progress: _target == 0
                                ? 0
                                : (_elapsed / _target).clamp(0.0, 1.0),
                            track: theme.colorScheme.primary
                                .withValues(alpha: 0.12),
                            fill: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      Text(
                        _fmt(_finished ? _target : _remaining),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (!_finished)
                Text(
                  _paused ? context.tr('walkPaused') : context.tr('walkNow'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              if (_finished) ...[
                const SizedBox(height: 8),
                Text(context.tr('walkDoneTitle'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    context.tr('walkDoneBody', {'n': '$_minutes'}),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge),
              ],
              if (!compact) const Spacer() else const SizedBox(height: 20),
              if (_finished)
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(_minutes),
                  child: Text(context.tr('walkFinish')),
                )
              else ...[
                FilledButton(
                  onPressed: _togglePause,
                  child: Text(
                      _paused ? context.tr('walkResume') : context.tr('walkPause')),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _stopEarly,
                  child: Text(context.tr('walkStopEarly')),
                ),
              ],
            ],
          );
          const pad = EdgeInsets.all(24);
          return compact
              ? SingleChildScrollView(padding: pad, child: content)
              : Padding(padding: pad, child: content);
        }),
      ),
    );
  }
}


/// A calm ring that fills as the walk goes on. No numbers on it: the timer in
/// the middle is the only number on this screen.
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.track,
    required this.fill,
  });

  final double progress;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Offset.zero & size;
    final ring = rect.deflate(stroke / 2 + 1);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(ring, 0, 6.283185307179586, false, base);
    if (progress <= 0) return;
    final sweep = 6.283185307179586 * progress;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = fill;
    canvas.drawArc(ring, -1.5707963267948966, sweep, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.fill != fill || old.track != track;
}
