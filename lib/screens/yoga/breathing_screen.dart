import 'package:flutter/material.dart';
import '../../data/breath_techniques.dart';
import '../../services/tts_service.dart';
import '../../theme/app_theme.dart';

/// A guided breathing session driven by a [BreathTechnique]: an expanding /
/// contracting circle, spoken phase cues, done in about a minute. Works for any
/// pattern (box, 4-7-8, coherent, extended-exhale, energize).
class BreathingScreen extends StatefulWidget {
  final BreathTechnique technique;
  const BreathingScreen({super.key, this.technique = BreathTechniques.box});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen>
    with SingleTickerProviderStateMixin {
  late final BreathTechnique _t = widget.technique;

  // One controller spans the whole session; we read its elapsed time to drive
  // both the circle and the phase cues, so any timing pattern works.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(seconds: _t.totalSeconds),
  );
  final _tts = TtsService();
  int _lastPhase = -1;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _tts.init().then((_) {
      if (!mounted) return;
      // Announce the phase we're actually in — init can resolve slowly, by
      // which time the controller may already be past the first phase.
      final phase = _phaseIndexAt(_elapsedSec);
      _tts.speak('${_t.name}. Follow the circle. ${_t.phases[phase].label}.');
      _lastPhase = phase;
    });
    _c.addListener(_onTick);
    _c.forward();
  }

  void _onTick() {
    if (_done) return;
    if (_c.isCompleted) {
      setState(() => _done = true);
      _tts.speak('Well done. Carry that calm with you.');
      return;
    }
    final phase = _phaseIndexAt(_elapsedSec);
    if (phase != _lastPhase) {
      _lastPhase = phase;
      _tts.speak(_t.phases[phase].label);
    }
    setState(() {});
  }

  double get _elapsedSec =>
      (_c.value * _t.totalSeconds).clamp(0, _t.totalSeconds.toDouble());

  /// Position within the current cycle (0 .. cycleSeconds).
  double get _cyclePos => _elapsedSec % _t.cycleSeconds;

  int _phaseIndexAt(double elapsed) {
    var pos = elapsed % _t.cycleSeconds;
    for (var i = 0; i < _t.phases.length; i++) {
      if (pos < _t.phases[i].seconds) return i;
      pos -= _t.phases[i].seconds;
    }
    return _t.phases.length - 1;
  }

  /// Circle scale (0.5 small .. 1.0 big): grows on inhale, holds, shrinks on
  /// exhale — interpolated smoothly within each phase.
  double _scale() {
    var pos = _cyclePos;
    double startScale = 0.55;
    for (final p in _t.phases) {
      final endScale = switch (p.kind) {
        BreathPhaseKind.inhale => 1.0,
        BreathPhaseKind.exhale => 0.55,
        BreathPhaseKind.hold => startScale,
      };
      if (pos < p.seconds) {
        final f = Curves.easeInOut.transform((pos / p.seconds).clamp(0.0, 1.0));
        return startScale + (endScale - startScale) * f;
      }
      pos -= p.seconds;
      startScale = endScale;
    }
    return startScale;
  }

  @override
  void dispose() {
    _c.removeListener(_onTick);
    _c.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = (_t.totalSeconds - _elapsedSec).ceil().clamp(
      0,
      _t.totalSeconds,
    );
    final phaseIdx = _phaseIndexAt(_elapsedSec);
    final phase = _t.phases[phaseIdx];
    // Seconds left in the current phase.
    var into = _cyclePos;
    for (var i = 0; i < phaseIdx; i++) {
      into -= _t.phases[i].seconds;
    }
    final phaseRemain = (phase.seconds - into).ceil().clamp(1, phase.seconds);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.4),
            radius: 1.4,
            colors: [AppTheme.stageTop, AppTheme.stageBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(
                      '${_t.emoji}  ${_t.name}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: !_done
                        ? Center(
                            child: Text(
                              '${remaining}s',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
              const Spacer(),
              if (_done) ...[
                const Icon(Icons.spa_rounded, size: 72, color: AppTheme.yoga),
                Gap.m,
                const Text(
                  'Well done 🌿',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Gap.xs,
                Text(
                  'Carry that calm with you.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                ),
              ] else ...[
                SizedBox(
                  width: 260,
                  height: 260,
                  child: Center(
                    child: Transform.scale(
                      scale: _scale(),
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppTheme.yoga.withValues(alpha: 0.85),
                              AppTheme.yoga.withValues(alpha: 0.25),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.yoga.withValues(alpha: 0.4),
                              blurRadius: 40,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Gap.l,
                Text(
                  phase.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Gap.xs,
                Text(
                  '$phaseRemain',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const Spacer(),
              if (_done)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.yoga,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: Text(
                    _t.pattern,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 12.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
