import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';

class WalkArgs {
  const WalkArgs({required this.minutes, required this.title});
  final int minutes;
  final String title;
}

/// The whole walk screen: one number, one button. It tells you when to stop.
class WalkPage extends StatefulWidget {
  const WalkPage({super.key, required this.args});
  final WalkArgs args;

  @override
  State<WalkPage> createState() => _WalkPageState();
}

class _WalkPageState extends State<WalkPage> {
  Timer? _timer;
  int _elapsed = 0;
  bool _paused = false;

  int get _target => widget.args.minutes * 60;
  int get _remaining => (_target - _elapsed).clamp(0, _target);
  bool get _finished => _remaining == 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_paused || _finished) return;
      setState(() => _elapsed++);
      if (_finished) {
        _timer?.cancel();
        HapticFeedback.mediumImpact();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _stopEarly() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(context.tr('walkStopEarly')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.tr('walkStopEarly'))),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.title),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _stopEarly,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                context.tr('walkTarget', {'n': '${widget.args.minutes}'}),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Text(
                _fmt(_finished ? _target : _remaining),
                textAlign: TextAlign.center,
                style: theme.textTheme.displayLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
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
                    context.tr('walkDoneBody',
                        {'n': '${widget.args.minutes}'}),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge),
              ],
              const Spacer(),
              if (_finished)
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(widget.args.minutes),
                  child: Text(context.tr('walkFinish')),
                )
              else ...[
                FilledButton(
                  onPressed: () => setState(() => _paused = !_paused),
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
          ),
        ),
      ),
    );
  }
}
