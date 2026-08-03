import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Muscle regions we can highlight on the figure.
enum MuscleGroup { shoulders, chest, arms, core, back, legs, fullBody }

/// Maps a routine step's `focus` text (e.g. "Chest & triceps", "Core",
/// "Legs & glutes") to the muscle regions to light up on the body map.
Set<MuscleGroup> muscleGroupsFor(String focus) {
  final f = focus.toLowerCase();
  if (f.contains('full body') ||
      f.contains('warm') ||
      f.contains('recovery') ||
      f.contains('relax') ||
      f.contains('breath') ||
      f.contains('ground')) {
    return {MuscleGroup.fullBody};
  }
  final s = <MuscleGroup>{};
  if (f.contains('leg') ||
      f.contains('glute') ||
      f.contains('hamstring') ||
      f.contains('quad') ||
      f.contains('hip')) {
    s.add(MuscleGroup.legs);
  }
  if (f.contains('chest')) s.add(MuscleGroup.chest);
  if (f.contains('shoulder') || f.contains('neck')) {
    s.add(MuscleGroup.shoulders);
  }
  if (f.contains('core') ||
      f.contains('abs') ||
      f.contains('oblique') ||
      f.contains('plank')) {
    s.add(MuscleGroup.core);
  }
  if (f.contains('back') || f.contains('spine') || f.contains('lat')) {
    s.add(MuscleGroup.back);
  }
  if (f.contains('bicep') || f.contains('tricep') || f.contains('arm')) {
    s.add(MuscleGroup.arms);
  }
  if (s.isEmpty) return {MuscleGroup.fullBody};
  return s;
}

/// Short human-readable label for the highlighted regions (for a caption).
String muscleLabel(Set<MuscleGroup> groups) {
  if (groups.contains(MuscleGroup.fullBody)) return 'Full body';
  const names = {
    MuscleGroup.shoulders: 'Shoulders',
    MuscleGroup.chest: 'Chest',
    MuscleGroup.arms: 'Arms',
    MuscleGroup.core: 'Core',
    MuscleGroup.back: 'Back',
    MuscleGroup.legs: 'Legs',
  };
  return groups.map((g) => names[g]).whereType<String>().join(' • ');
}

/// An anatomical front-view muscle chart: a grey muscular figure with the
/// targeted muscle group(s) shaded red and gently pulsing, so the user sees
/// exactly *where* the current exercise is working.
class BodyMap extends StatefulWidget {
  final Set<MuscleGroup> highlighted;
  final Color accent;
  final double size; // height of the figure

  const BodyMap({
    super.key,
    required this.highlighted,
    required this.accent,
    this.size = 190,
  });

  @override
  State<BodyMap> createState() => _BodyMapState();
}

class _BodyMapState extends State<BodyMap> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, _) => CustomPaint(
        size: Size(widget.size * 0.56, widget.size),
        painter: _AnatomyPainter(
          highlighted: widget.highlighted,
          pulse: Curves.easeInOut.transform(_pulse.value),
        ),
      ),
    );
  }
}

class _AnatomyPainter extends CustomPainter {
  final Set<MuscleGroup> highlighted;
  final double pulse;

  _AnatomyPainter({required this.highlighted, required this.pulse});

  bool _hot(MuscleGroup g) =>
      highlighted.contains(g) || highlighted.contains(MuscleGroup.fullBody);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // Mirror an x-offset from centre.
    double lx(double dx) => cx - dx * w;
    double rx(double dx) => cx + dx * w;
    double y(double dy) => dy * h;

    // ---- Paints ----
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, w * 0.012)
      ..color = const Color(0xFF5B6169)
      ..strokeJoin = StrokeJoin.round;
    final bodyBase = Paint()..color = const Color(0xFF7C838C);
    final muscleGrey = Paint()..color = const Color(0xFF9AA1AA);
    final red = Color.lerp(
      const Color(0xFFEF5350),
      const Color(0xFFD32F2F),
      pulse,
    )!;
    final redFill = Paint()..color = red;
    final redGlow = Paint()
      ..color = red.withValues(alpha: 0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 + 6 * pulse);

    void draw(Path p, bool hot) {
      if (hot) {
        canvas.drawPath(p, redGlow);
        canvas.drawPath(p, redFill);
      } else {
        canvas.drawPath(p, muscleGrey);
      }
      canvas.drawPath(p, outline);
    }

    // ---- Connective silhouette (behind the muscles, no gaps) ----
    final silhouette = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(cx, y(0.065)),
          width: w * 0.19,
          height: h * 0.12,
        ),
      )
      ..addRect(Rect.fromLTRB(lx(0.055), y(0.10), rx(0.055), y(0.16)))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(lx(0.17), y(0.16), rx(0.17), y(0.50)),
          Radius.circular(w * 0.06),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(lx(0.35), y(0.18), lx(0.24), y(0.53)),
          Radius.circular(w * 0.05),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(rx(0.24), y(0.18), rx(0.35), y(0.53)),
          Radius.circular(w * 0.05),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(lx(0.14), y(0.50), lx(0.005), y(0.965)),
          Radius.circular(w * 0.05),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(rx(0.005), y(0.50), rx(0.14), y(0.965)),
          Radius.circular(w * 0.05),
        ),
      );
    canvas.drawPath(silhouette, bodyBase);

    // ---- Muscle groups ----
    // Trapezius (upper back / neck slope) — used for shoulders & back.
    final traps = Path()
      ..moveTo(lx(0.05), y(0.135))
      ..lineTo(lx(0.24), y(0.185))
      ..lineTo(lx(0.13), y(0.205))
      ..lineTo(cx, y(0.185))
      ..lineTo(rx(0.13), y(0.205))
      ..lineTo(rx(0.24), y(0.185))
      ..lineTo(rx(0.05), y(0.135))
      ..close();
    draw(traps, _hot(MuscleGroup.shoulders) || _hot(MuscleGroup.back));

    // Deltoids (shoulders).
    for (final sign in [-1.0, 1.0]) {
      final d = Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset(cx + sign * w * 0.245, y(0.20)),
            width: w * 0.19,
            height: h * 0.11,
          ),
        );
      draw(d, _hot(MuscleGroup.shoulders));
    }

    // Pectorals (chest).
    for (final sign in [-1.0, 1.0]) {
      final s = sign;
      final pec = Path()
        ..moveTo(cx + s * w * 0.02, y(0.205))
        ..quadraticBezierTo(
          cx + s * w * 0.21,
          y(0.205),
          cx + s * w * 0.205,
          y(0.245),
        )
        ..quadraticBezierTo(
          cx + s * w * 0.19,
          y(0.30),
          cx + s * w * 0.05,
          y(0.295),
        )
        ..quadraticBezierTo(
          cx + s * w * 0.03,
          y(0.25),
          cx + s * w * 0.02,
          y(0.205),
        )
        ..close();
      draw(pec, _hot(MuscleGroup.chest));
    }

    // Biceps (upper arm) + forearms.
    for (final sign in [-1.0, 1.0]) {
      final bicep = Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset(cx + sign * w * 0.285, y(0.31)),
            width: w * 0.13,
            height: h * 0.17,
          ),
        );
      final forearm = Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset(cx + sign * w * 0.31, y(0.46)),
            width: w * 0.11,
            height: h * 0.16,
          ),
        );
      draw(bicep, _hot(MuscleGroup.arms));
      draw(forearm, _hot(MuscleGroup.arms));
    }

    // Abdominals (rectus) + obliques.
    final abs = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(lx(0.10), y(0.31), rx(0.10), y(0.46)),
          Radius.circular(w * 0.03),
        ),
      );
    draw(abs, _hot(MuscleGroup.core));
    for (final sign in [-1.0, 1.0]) {
      final ob = Path()
        ..moveTo(cx + sign * w * 0.105, y(0.325))
        ..lineTo(cx + sign * w * 0.155, y(0.37))
        ..lineTo(cx + sign * w * 0.10, y(0.455))
        ..close();
      draw(ob, _hot(MuscleGroup.core));
    }
    // Six-pack definition lines (only meaningful when abs are grey/red).
    final absLines = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, w * 0.008)
      ..color = const Color(0xFF5B6169).withValues(alpha: 0.6);
    canvas.drawLine(Offset(cx, y(0.315)), Offset(cx, y(0.455)), absLines);
    for (final ry in [0.35, 0.39, 0.43]) {
      canvas.drawLine(
        Offset(lx(0.09), y(ry)),
        Offset(rx(0.09), y(ry)),
        absLines,
      );
    }

    // Pelvis (structural, always grey).
    final pelvis = Path()
      ..moveTo(lx(0.11), y(0.46))
      ..lineTo(rx(0.11), y(0.46))
      ..lineTo(rx(0.08), y(0.52))
      ..lineTo(lx(0.08), y(0.52))
      ..close();
    canvas.drawPath(pelvis, muscleGrey);
    canvas.drawPath(pelvis, outline);

    // Quadriceps (thighs) + calves.
    for (final sign in [-1.0, 1.0]) {
      final s = sign;
      final quad = Path()
        ..moveTo(cx + s * w * 0.12, y(0.51))
        ..quadraticBezierTo(
          cx + s * w * 0.165,
          y(0.62),
          cx + s * w * 0.10,
          y(0.71),
        )
        ..lineTo(cx + s * w * 0.02, y(0.71))
        ..quadraticBezierTo(
          cx + s * w * 0.03,
          y(0.60),
          cx + s * w * 0.045,
          y(0.51),
        )
        ..close();
      final calf = Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset(cx + s * w * 0.075, y(0.83)),
            width: w * 0.12,
            height: h * 0.20,
          ),
        );
      draw(quad, _hot(MuscleGroup.legs));
      draw(calf, _hot(MuscleGroup.legs));
    }

    // Head (always grey, drawn last so it sits on top of the neck).
    final head = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(cx, y(0.065)),
          width: w * 0.19,
          height: h * 0.12,
        ),
      );
    canvas.drawPath(head, muscleGrey);
    canvas.drawPath(head, outline);
  }

  @override
  bool shouldRepaint(_AnatomyPainter old) =>
      old.pulse != pulse || old.highlighted != highlighted;
}
