/// Wall-clock arithmetic for the walk timer.
///
/// The timer counts real time, not ticks. A phone that locks its screen, or a
/// system that suspends the app, stops the periodic callbacks but does not stop
/// the walk, and a tick counter silently loses those minutes. That is the
/// failure the big walking apps get reviewed for: "it stopped counting halfway
/// and I did not notice until the end".
int elapsedSeconds({
  required DateTime? runningSince,
  required Duration banked,
  required DateTime now,
}) {
  var total = banked;
  if (runningSince != null) {
    final live = now.difference(runningSince);
    if (!live.isNegative) total += live;
  }
  final seconds = total.inSeconds;
  return seconds < 0 ? 0 : seconds;
}
