import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The app's living identity: sun, green hills, a winding path and footprints,
/// drawn programmatically so it is crisp in both languages and themes.
/// A slow, tasteful motion: the sun breathes and the path dashes drift.
class WalkScene extends StatefulWidget {
  const WalkScene({super.key, this.height = 190});
  final double height;

  @override
  State<WalkScene> createState() => _WalkSceneState();
}

class _WalkSceneState extends State<WalkScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            painter: _ScenePainter(t: _c.value, dark: dark),
          ),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.t, required this.dark});
  final double t;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Sky.
    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dark
            ? const [Color(0xFF123B2A), Color(0xFF1D5C3D)]
            : const [Color(0xFFBFE8FF), Color(0xFFFFF3D6)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);

    // Sun with soft rays, breathing gently.
    final sunC = Offset(w * 0.82, h * 0.30);
    final sunR = h * (0.16 + 0.012 * math.sin(t * math.pi * 2));
    canvas.drawCircle(
        sunC, sunR * 1.55, Paint()..color = const Color(0xFFFFC94D).withValues(alpha: 0.28));
    canvas.drawCircle(sunC, sunR, Paint()..color = const Color(0xFFFFB703));

    // Clouds.
    final cloud = Paint()..color = Colors.white.withValues(alpha: dark ? 0.18 : 0.85);
    for (final (cx, cy, s) in [(0.18, 0.22, 1.0), (0.52, 0.14, 0.7)]) {
      final base = Offset(w * cx + 6 * math.sin(t * math.pi * 2 + cx * 9), h * cy);
      canvas.drawCircle(base, 16 * s, cloud);
      canvas.drawCircle(base + Offset(20 * s, 3 * s), 12 * s, cloud);
      canvas.drawCircle(base + Offset(-20 * s, 4 * s), 11 * s, cloud);
    }

    // Hills, back then front.
    void hill(double top, Color color, double phase) {
      final p = Path()..moveTo(0, h);
      p.lineTo(0, h * top);
      p.quadraticBezierTo(w * 0.30, h * (top - 0.22 + phase), w * 0.55, h * top);
      p.quadraticBezierTo(w * 0.80, h * (top + 0.16), w, h * (top - 0.06));
      p.lineTo(w, h);
      p.close();
      canvas.drawPath(p, Paint()..color = color);
    }

    hill(0.58, dark ? const Color(0xFF2C6B49) : const Color(0xFF7BC47F), 0);
    hill(0.74, dark ? const Color(0xFF1E4D33) : const Color(0xFF3E9B4F), 0.04);

    // Trees: trunk + canopy circles.
    for (final (tx, ty, s) in [(0.10, 0.66, 1.0), (0.90, 0.70, 0.8), (0.68, 0.60, 0.6)]) {
      final trunk = Paint()..color = const Color(0xFF7A4A21);
      canvas.drawRect(
          Rect.fromLTWH(w * tx - 3 * s, h * ty, 6 * s, 22 * s), trunk);
      final leaf = Paint()
        ..color = dark ? const Color(0xFF57B06B) : const Color(0xFF2E7D32);
      canvas.drawCircle(Offset(w * tx, h * ty - 12 * s), 16 * s, leaf);
      canvas.drawCircle(Offset(w * tx - 12 * s, h * ty - 2 * s), 11 * s, leaf);
      canvas.drawCircle(Offset(w * tx + 12 * s, h * ty - 2 * s), 11 * s, leaf);
    }

    // Winding path from bottom-left to the sun hill.
    final path = Path()
      ..moveTo(w * 0.08, h)
      ..cubicTo(w * 0.30, h * 0.86, w * 0.22, h * 0.74, w * 0.45, h * 0.70)
      ..cubicTo(w * 0.66, h * 0.66, w * 0.62, h * 0.56, w * 0.80, h * 0.50);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.10
        ..strokeCap = StrokeCap.round
        ..color = dark ? const Color(0xFFE8D8B0) : const Color(0xFFF7E3B0),
    );
    // Dashed centre line drifting with time.
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AppColors.coral;
    for (final metric in path.computeMetrics()) {
      var d = (t * 24) % 24;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 10, metric.length)), dash);
        d += 24;
      }
      // Footprints along the path.
      final foot = Paint()..color = AppColors.coral.withValues(alpha: 0.85);
      for (var i = 0; i < 5; i++) {
        final at = metric.getTangentForOffset(metric.length * (0.12 + i * 0.18));
        if (at == null) continue;
        final side = i.isEven ? 9.0 : -9.0;
        final normal = Offset(-math.sin(at.angle), math.cos(at.angle));
        canvas.save();
        canvas.translate(at.position.dx + normal.dx * side,
            at.position.dy + normal.dy * side);
        canvas.rotate(at.angle + math.pi / 2);
        canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 7, height: 12), foot);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.t != t || old.dark != dark;
}
