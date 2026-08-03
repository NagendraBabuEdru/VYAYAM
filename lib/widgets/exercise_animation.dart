import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../models/routine.dart';
import 'body_map.dart' show MuscleGroup;

/// A shaded, volumetric figure that performs the movement on a dark "stage":
/// capsule limbs with depth shading, a soft ground shadow, and the working
/// body parts glowing red so the impact is visible while the figure moves.
class ExerciseAnimation extends StatefulWidget {
  final MovementAnim anim;
  final Set<MuscleGroup> highlighted;
  final double size;

  const ExerciseAnimation({
    super.key,
    required this.anim,
    this.highlighted = const {},
    this.size = 240,
  });

  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<ExerciseAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _period(widget.anim),
  )..repeat(reverse: true);

  Duration _period(MovementAnim a) => switch (a) {
    MovementAnim.march => const Duration(milliseconds: 620),
    MovementAnim.pushUp => const Duration(milliseconds: 1150),
    MovementAnim.plank => const Duration(milliseconds: 1900),
    MovementAnim.catCow => const Duration(milliseconds: 1700),
    MovementAnim.crunch => const Duration(milliseconds: 1250),
    MovementAnim.bridge => const Duration(milliseconds: 1350),
    _ => const Duration(milliseconds: 1250),
  };

  @override
  void didUpdateWidget(ExerciseAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anim != widget.anim) {
      _c
        ..duration = _period(widget.anim)
        ..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => CustomPaint(
        size: Size(widget.size, widget.size),
        painter: _VolumetricFigurePainter(
          anim: widget.anim,
          t: Curves.easeInOut.transform(_c.value),
          highlighted: widget.highlighted,
        ),
      ),
    );
  }
}

class _VolumetricFigurePainter extends CustomPainter {
  final MovementAnim anim;
  final double t;
  final Set<MuscleGroup> highlighted;

  _VolumetricFigurePainter({
    required this.anim,
    required this.t,
    required this.highlighted,
  });

  // Stage palette (figure is lit against the dark stage container).
  static const _skin = Color(0xFFE9ECF2);
  static const _skinShade = Color(0xFFB9C0CC);
  static const _far = Color(0xFF8E96A3);
  static const _hot = Color(0xFFFF453A);
  static const _hotShade = Color(0xFFD32F2F);

  bool get _all => highlighted.contains(MuscleGroup.fullBody);
  bool get _hotLegs => _all || highlighted.contains(MuscleGroup.legs);
  bool get _hotArms => _all || highlighted.contains(MuscleGroup.arms);
  bool get _hotTorso =>
      _all ||
      highlighted.contains(MuscleGroup.core) ||
      highlighted.contains(MuscleGroup.back) ||
      highlighted.contains(MuscleGroup.chest);
  bool get _hotShoulders => _all || highlighted.contains(MuscleGroup.shoulders);

  late Canvas _canvas;
  late double _w;

  /// Draws one limb segment as a shaded capsule. [hot] = glowing red,
  /// [far] = the limb on the far side of the body (dimmer, thinner).
  void _bone(Offset a, Offset b, {bool hot = false, bool far = false}) {
    final width = _w * (far ? 0.072 : 0.098);

    if (hot && !far) {
      final glow = Paint()
        ..color = _hot.withValues(alpha: 0.55)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * 1.7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      _canvas.drawLine(a, b, glow);
    }

    // Shaded underside for depth.
    final shade = Paint()
      ..color = far
          ? _far.withValues(alpha: 0.6)
          : (hot ? _hotShade : _skinShade)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    _canvas.drawLine(
      a.translate(_w * 0.010, _w * 0.014),
      b.translate(_w * 0.010, _w * 0.014),
      shade,
    );

    // Main lit surface.
    final main = Paint()
      ..color = far ? _far : (hot ? _hot : _skin)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    _canvas.drawLine(a, b, main);

    // Specular top highlight.
    final spec = Paint()
      ..color = Colors.white.withValues(alpha: far ? 0.10 : 0.28)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width * 0.30;
    _canvas.drawLine(
      a.translate(-_w * 0.008, -_w * 0.012),
      b.translate(-_w * 0.008, -_w * 0.012),
      spec,
    );
  }

  void _head(Offset c, {bool hot = false}) {
    final r = _w * 0.088;
    if (hot) {
      _canvas.drawCircle(
        c,
        r * 1.5,
        Paint()
          ..color = _hot.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.45),
        colors: [
          hot ? const Color(0xFFFF7A6E) : Colors.white,
          hot ? _hotShade : _skinShade,
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    _canvas.drawCircle(c, r, paint);
  }

  void _shadow(Offset center, double width) {
    _canvas.drawOval(
      Rect.fromCenter(center: center, width: width, height: width * 0.16),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    _canvas = canvas;
    _w = size.width;
    final w = size.width;
    final h = size.height;
    Offset p(double x, double y) => Offset(x * w, y * h);

    switch (anim) {
      case MovementAnim.squat:
        {
          _shadow(p(0.5, 0.93), w * 0.5);
          final drop = 0.16 * t;
          final lean = 0.05 * t;
          final hip = p(0.5 - lean, 0.52 + drop);
          final shoulder = p(0.5 - lean * 2, 0.32 + drop * 0.7);
          final headC = p(0.5 - lean * 2.4, 0.205 + drop * 0.6);
          final knee = p(0.44 + 0.06 * t, 0.70 + drop * 0.5);
          final ankle = p(0.46, 0.90);
          final hand = p(0.60, 0.40 + drop * 0.7);
          // Far side first.
          _bone(
            hip.translate(0.04 * w, 0),
            knee.translate(0.05 * w, 0),
            far: true,
            hot: _hotLegs,
          );
          _bone(
            knee.translate(0.05 * w, 0),
            ankle.translate(0.06 * w, 0),
            far: true,
            hot: _hotLegs,
          );
          _bone(shoulder, hip, hot: _hotTorso);
          _bone(hip, knee, hot: _hotLegs);
          _bone(knee, ankle, hot: _hotLegs);
          _bone(shoulder, hand, hot: _hotArms);
          _head(headC);
          break;
        }
      case MovementAnim.march:
        {
          _shadow(p(0.5, 0.93), w * 0.42);
          final hip = p(0.5, 0.50);
          final shoulder = p(0.5, 0.30);
          final headC = p(0.5, 0.195);
          final nearLift = t, farLift = 1 - t;
          final nearKnee = p(0.5 + 0.05 * nearLift, 0.70 - 0.14 * nearLift);
          final nearAnkle = p(0.5 + 0.11 * nearLift, 0.88 - 0.20 * nearLift);
          final farKnee = p(0.48 - 0.02 * farLift, 0.70 - 0.10 * farLift);
          final farAnkle = p(0.44 - 0.02 * farLift, 0.88 - 0.16 * farLift);
          _bone(hip, farKnee, far: true, hot: _hotLegs);
          _bone(farKnee, farAnkle, far: true, hot: _hotLegs);
          _bone(
            shoulder,
            p(0.5 - 0.11 * nearLift, 0.45),
            far: true,
            hot: _hotArms,
          );
          _bone(shoulder, hip, hot: _hotTorso);
          _bone(hip, nearKnee, hot: _hotLegs);
          _bone(nearKnee, nearAnkle, hot: _hotLegs);
          _bone(shoulder, p(0.5 + 0.11 * farLift, 0.45), hot: _hotArms);
          _head(headC);
          break;
        }
      case MovementAnim.standingArms:
        {
          _shadow(p(0.5, 0.93), w * 0.42);
          final hip = p(0.5, 0.55);
          final shoulder = p(0.5, 0.32);
          final headC = p(0.5, 0.21);
          // Far arm.
          final farElbow = p(0.5 - 0.12, 0.46);
          final farHand = Offset.lerp(
            p(0.5 - 0.15, 0.62),
            p(0.5 - 0.03, 0.335),
            t,
          )!;
          _bone(shoulder, farElbow, far: true, hot: _hotArms || _hotShoulders);
          _bone(farElbow, farHand, far: true, hot: _hotArms || _hotShoulders);
          // Legs.
          _bone(hip, p(0.455, 0.72), far: true, hot: _hotLegs);
          _bone(p(0.455, 0.72), p(0.465, 0.90), far: true, hot: _hotLegs);
          _bone(hip, p(0.55, 0.72), hot: _hotLegs);
          _bone(p(0.55, 0.72), p(0.545, 0.90), hot: _hotLegs);
          _bone(shoulder, hip, hot: _hotTorso);
          // Near arm curls/raises with t.
          final elbow = p(0.5 + 0.12, 0.46);
          final hand = Offset.lerp(
            p(0.5 + 0.15, 0.62),
            p(0.5 + 0.03, 0.335),
            t,
          )!;
          _bone(shoulder, elbow, hot: _hotArms || _hotShoulders);
          _bone(elbow, hand, hot: _hotArms || _hotShoulders);
          _head(headC);
          break;
        }
      case MovementAnim.forwardFold:
        {
          _shadow(p(0.5, 0.93), w * 0.42);
          final hip = p(0.5, 0.55);
          final ang = (math.pi / 2) * (0.15 + 0.75 * t);
          const torsoLen = 0.26;
          final shoulder = Offset(
            hip.dx + torsoLen * w * math.sin(ang) * 0.9,
            hip.dy - torsoLen * h * math.cos(ang),
          );
          final headC = Offset(
            shoulder.dx + 0.085 * w * math.sin(ang),
            shoulder.dy + (0.10 * h) * (0.3 + 0.7 * t) - 0.02 * h,
          );
          _bone(hip, p(0.455, 0.74), far: true, hot: _hotLegs);
          _bone(p(0.455, 0.74), p(0.465, 0.90), far: true, hot: _hotLegs);
          _bone(hip, p(0.55, 0.74), hot: _hotLegs);
          _bone(p(0.55, 0.74), p(0.545, 0.90), hot: _hotLegs);
          _bone(shoulder, hip, hot: _hotTorso);
          final hand = Offset.lerp(p(0.63, 0.50), p(0.60, 0.83), t)!;
          _bone(shoulder, hand, hot: _hotArms);
          _head(headC);
          break;
        }
      case MovementAnim.catCow:
        {
          _shadow(p(0.5, 0.90), w * 0.62);
          final hand = p(0.30, 0.62);
          final knee = p(0.70, 0.62);
          final shoulder = p(0.345, 0.50);
          final hipJ = p(0.655, 0.50);
          final arch = (t - 0.5) * 0.17;
          final mid = p(0.5, 0.48 - arch);
          // Far-side supports.
          _bone(
            p(0.345, 0.62).translate(0.03 * w, 0),
            p(0.345, 0.87).translate(0.03 * w, 0),
            far: true,
            hot: _hotArms,
          );
          _bone(
            knee.translate(0.03 * w, 0),
            p(0.70, 0.87).translate(0.03 * w, 0),
            far: true,
            hot: _hotLegs,
          );
          _bone(hand, p(0.30, 0.87), hot: _hotArms); // front arm
          _bone(knee, p(0.70, 0.87), hot: _hotLegs); // back shin
          _bone(shoulder, hand.translate(0, -0.02 * h), hot: _hotArms);
          _bone(hipJ, knee, hot: _hotLegs);
          // Arching spine — the star of cat-cow.
          _bone(shoulder, mid, hot: _hotTorso);
          _bone(mid, hipJ, hot: _hotTorso);
          final headC = Offset(
            shoulder.dx - 0.075 * w,
            shoulder.dy + arch * h * 2.1 + 0.015 * h,
          );
          _head(headC);
          break;
        }
      case MovementAnim.pushUp:
        {
          _shadow(p(0.58, 0.88), w * 0.66);
          final drop = 0.12 * t;
          final shoulder = p(0.40, 0.52 + drop);
          final hip = p(0.61, 0.56 + drop * 0.55);
          final ankle = p(0.84, 0.63);
          final headC = p(0.315, 0.495 + drop);
          final hand = p(0.385, 0.84);
          final elbow = Offset(
            hand.dx - 0.035 * w,
            (shoulder.dy + hand.dy) / 2 + drop * h * 0.9,
          );
          // Far arm.
          _bone(
            shoulder.translate(0.035 * w, 0),
            elbow.translate(0.05 * w, 0),
            far: true,
            hot: _hotArms,
          );
          _bone(
            elbow.translate(0.05 * w, 0),
            hand.translate(0.06 * w, 0),
            far: true,
            hot: _hotArms,
          );
          _bone(shoulder, hip, hot: _hotTorso);
          _bone(hip, ankle, hot: _hotLegs);
          _bone(shoulder, elbow, hot: _hotArms);
          _bone(elbow, hand, hot: _hotArms);
          _head(headC);
          break;
        }
      case MovementAnim.plank:
        {
          _shadow(p(0.58, 0.88), w * 0.66);
          final bob = 0.012 * t;
          final shoulder = p(0.40, 0.55 + bob);
          final hip = p(0.61, 0.575 + bob);
          final ankle = p(0.84, 0.635 + bob);
          final headC = p(0.315, 0.525 + bob);
          final elbow = p(0.385, 0.72);
          _bone(
            shoulder.translate(0.035 * w, 0),
            elbow.translate(0.045 * w, 0),
            far: true,
            hot: _hotArms,
          );
          _bone(shoulder, hip, hot: _hotTorso);
          _bone(hip, ankle, hot: _hotLegs);
          _bone(shoulder, elbow, hot: _hotArms);
          _bone(elbow, p(0.43, 0.84), hot: _hotArms);
          _head(headC);
          break;
        }
      case MovementAnim.crunch:
        {
          _shadow(p(0.55, 0.88), w * 0.6);
          final hip = p(0.56, 0.72);
          final knee = p(0.43, 0.56);
          final foot = p(0.33, 0.79);
          final curl = t;
          final shoulder = Offset.lerp(p(0.77, 0.735), p(0.66, 0.585), curl)!;
          final headC = Offset.lerp(p(0.855, 0.715), p(0.60, 0.545), curl)!;
          _bone(
            hip,
            knee.translate(0.03 * w, 0.015 * h),
            far: true,
            hot: _hotLegs,
          );
          _bone(hip, knee, hot: _hotLegs);
          _bone(knee, foot, hot: _hotLegs);
          _bone(hip, shoulder, hot: _hotTorso);
          final hand = Offset.lerp(p(0.815, 0.615), p(0.60, 0.475), curl)!;
          _bone(shoulder, hand, hot: _hotArms);
          _head(headC);
          break;
        }
      case MovementAnim.bridge:
        {
          _shadow(p(0.52, 0.88), w * 0.62);
          final lift = 0.145 * t;
          final shoulder = p(0.72, 0.735);
          final hip = p(0.50, 0.71 - lift);
          final knee = p(0.355, 0.60 - lift * 0.3);
          final foot = p(0.30, 0.82);
          final headC = p(0.805, 0.73);
          _bone(
            hip.translate(0.02 * w, 0.01 * h),
            knee.translate(0.03 * w, 0.01 * h),
            far: true,
            hot: _hotLegs,
          );
          _bone(shoulder, hip, hot: _hotTorso);
          _bone(hip, knee, hot: _hotLegs);
          _bone(knee, foot, hot: _hotLegs);
          _head(headC);
          break;
        }
      case MovementAnim.none:
        break;
    }
  }

  @override
  bool shouldRepaint(_VolumetricFigurePainter old) =>
      old.t != t || old.anim != anim || old.highlighted != highlighted;
}
