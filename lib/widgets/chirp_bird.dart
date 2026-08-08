import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Chirp — Vyayam's little wellness buddy, drawn entirely in code (no assets,
/// same technique as the exercise figures). Gently bobs, flaps and blinks so it
/// feels alive. Reused at any [size] — corner mascot, hub header, reward popups.
class ChirpBird extends StatefulWidget {
  final double size;
  final bool animate;
  const ChirpBird({super.key, this.size = 64, this.animate = true});

  @override
  State<ChirpBird> createState() => _ChirpBirdState();
}

class _ChirpBirdState extends State<ChirpBird>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _ChirpPainter(widget.animate ? _c.value : 0.2),
        ),
      ),
    );
  }
}

class _ChirpPainter extends CustomPainter {
  final double t; // 0..1 loop
  _ChirpPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bob = math.sin(t * 2 * math.pi) * h * 0.03; // gentle up/down
    final flap = math.sin(t * 2 * math.pi * 2) * 0.35; // wing angle

    // Blink: eyes shut briefly near the end of the loop.
    double blink = 1;
    if (t > 0.90 && t < 0.97) {
      final p = (t - 0.90) / 0.07; // 0..1 across the blink window
      blink = (1 - math.sin(p * math.pi)).clamp(0.08, 1.0);
    }

    canvas.translate(0, bob);
    final cx = w / 2;

    const coral = AppTheme.energy;
    final coralDark = Color.lerp(coral, Colors.black, 0.18)!;
    const belly = Color(0xFFFFE9D6);
    const beak = Color(0xFFFFB020);

    // Ground shadow (fixed, ignores the bob for a floating feel).
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.94 - bob),
        width: w * 0.5,
        height: h * 0.09,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );

    // Tail feathers behind the body.
    final tailPaint = Paint()..color = coralDark;
    final tail = Path()
      ..moveTo(cx - w * 0.28, h * 0.6)
      ..lineTo(cx - w * 0.46, h * 0.5)
      ..lineTo(cx - w * 0.30, h * 0.72)
      ..close();
    canvas.drawPath(tail, tailPaint);

    // Body — a plump rounded teardrop.
    final bodyRect = Rect.fromCenter(
      center: Offset(cx, h * 0.56),
      width: w * 0.62,
      height: h * 0.66,
    );
    canvas.drawOval(bodyRect, Paint()..color = coral);

    // Belly highlight.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.03, h * 0.64),
        width: w * 0.4,
        height: h * 0.42,
      ),
      Paint()..color = belly,
    );

    // Wings — one on each side, flapping in mirror.
    final wing = Path()
      ..moveTo(0, -h * 0.12)
      ..quadraticBezierTo(w * 0.22, 0, 0, h * 0.14)
      ..quadraticBezierTo(-w * 0.04, 0, 0, -h * 0.12)
      ..close();
    final wingPaint = Paint()..color = coralDark;
    for (final side in [1.0, -1.0]) {
      canvas.save();
      canvas.translate(cx + side * w * 0.16, h * 0.54);
      canvas.scale(side, 1);
      canvas.rotate(flap);
      canvas.drawPath(wing, wingPaint);
      canvas.restore();
    }

    // Crest tuft.
    final crest = Paint()..color = coralDark;
    for (final dx in [-0.05, 0.0, 0.05]) {
      final p = Path()
        ..moveTo(cx + w * dx, h * 0.26)
        ..lineTo(cx + w * dx - w * 0.02, h * 0.14)
        ..lineTo(cx + w * dx + w * 0.03, h * 0.24)
        ..close();
      canvas.drawPath(p, crest);
    }

    // Eyes.
    final eyeY = h * 0.46;
    for (final dx in [-0.11, 0.11]) {
      final ec = Offset(cx + w * dx, eyeY);
      canvas.drawOval(
        Rect.fromCenter(center: ec, width: w * 0.14, height: w * 0.16 * blink),
        Paint()..color = Colors.white,
      );
      if (blink > 0.4) {
        canvas.drawCircle(
          Offset(ec.dx + w * 0.015, eyeY),
          w * 0.045 * blink,
          Paint()..color = const Color(0xFF20222E),
        );
        canvas.drawCircle(
          Offset(ec.dx + w * 0.03, eyeY - w * 0.02),
          w * 0.015,
          Paint()..color = Colors.white,
        );
      }
    }

    // Beak — a small diamond between the eyes.
    final beakPath = Path()
      ..moveTo(cx, eyeY + h * 0.06)
      ..lineTo(cx - w * 0.05, eyeY + h * 0.11)
      ..lineTo(cx, eyeY + h * 0.16)
      ..lineTo(cx + w * 0.05, eyeY + h * 0.11)
      ..close();
    canvas.drawPath(beakPath, Paint()..color = beak);

    // Cheeks.
    final blush = Paint()..color = const Color(0x33FF3B6B);
    canvas.drawCircle(Offset(cx - w * 0.2, eyeY + h * 0.07), w * 0.05, blush);
    canvas.drawCircle(Offset(cx + w * 0.2, eyeY + h * 0.07), w * 0.05, blush);

    // Feet — little legs with three splayed toes each.
    final feet = Paint()
      ..color = beak
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      final x = cx + side * w * 0.08;
      const legTop = 0.86, legBottom = 0.92;
      canvas.drawLine(Offset(x, h * legTop), Offset(x, h * legBottom), feet);
      final ankle = Offset(x, h * legBottom);
      canvas.drawLine(ankle, ankle + Offset(-w * 0.04, w * 0.025), feet);
      canvas.drawLine(ankle, ankle + Offset(0, w * 0.03), feet);
      canvas.drawLine(ankle, ankle + Offset(w * 0.04, w * 0.025), feet);
    }
  }

  @override
  bool shouldRepaint(covariant _ChirpPainter old) => old.t != t;
}
