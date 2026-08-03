import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/routine.dart';
import '../../providers/app_state.dart';
import '../../services/media_library.dart';
import '../../services/tts_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/body_map.dart';
import '../../widgets/exercise_animation.dart';

/// The heart of Vyayam: a hands-free, voice-guided routine player.
///
/// It walks through each [ExerciseStep] with a countdown, speaks the cue aloud,
/// auto-advances, and lets the user pause/skip. On finish it records the
/// session for the streak.
class WorkoutPlayerScreen extends StatefulWidget {
  final Routine routine;
  final Color accent;
  const WorkoutPlayerScreen({
    super.key,
    required this.routine,
    required this.accent,
  });

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  final _tts = TtsService();
  Timer? _timer;
  int _stepIndex = 0;
  int _remaining = 0;
  bool _paused = false;
  bool _finished = false;
  bool _saving = false;
  final Set<int> _skippedSteps = {};
  DateTime? _startedAt;
  DateTime? _endedAt;
  String _intensity = 'just right';

  ExerciseStep get _step => widget.routine.steps[_stepIndex];
  int get _total => widget.routine.steps.length;

  @override
  void initState() {
    super.initState();
    _tts.init().then((_) {
      if (mounted) _startStep();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tts.stop();
    super.dispose();
  }

  void _startStep() {
    _startedAt ??= DateTime.now();
    _remaining = _step.durationSec;
    _paused = false;
    setState(() {});
    _tts.speak(_step.voiceCue);
    _tick();
  }

  void _tick() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_paused) return;
      setState(() => _remaining--);
      // Spoken countdown for the final moments.
      if (_remaining == 3) _tts.speak('Three');
      if (_remaining <= 0) {
        t.cancel();
        _skippedSteps.remove(_stepIndex); // completed for real this time
        _advance();
      }
    });
  }

  void _advance() {
    if (_stepIndex < _total - 1) {
      setState(() => _stepIndex++);
      _startStep();
    } else {
      _complete();
    }
  }

  void _skip() {
    _timer?.cancel();
    _skippedSteps.add(_stepIndex);
    _advance();
  }

  void _back() {
    if (_stepIndex == 0) return;
    _timer?.cancel();
    setState(() => _stepIndex--);
    _startStep();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _tts.stop();
    } else {
      _tts.speak(_step.name);
    }
  }

  void _complete() {
    _timer?.cancel();
    _endedAt ??= DateTime.now();
    setState(() => _finished = true);
    _tts.speak('Well done. Session complete.');
  }

  double get _completionFraction =>
      ((_total - _skippedSteps.length) / _total).clamp(0.0, 1.0);

  int get _durationSec => _startedAt == null
      ? 0
      : (_endedAt ?? DateTime.now()).difference(_startedAt!).inSeconds;

  /// Estimated burn for the work actually done — skipped steps don't count.
  int _caloriesFor(BuildContext context) {
    final p = context.read<AppState>().profile;
    final weight = p?.weightKg ?? 65;
    final mult = switch (_intensity) {
      'easy' => 0.9,
      'tough' => 1.1,
      _ => 1.0,
    };
    final full = widget.routine.estimatedCalories(
      weight,
      intensity: mult,
      hasWeights: p?.hasWeights ?? false,
    );
    return (full * _completionFraction).round();
  }

  Future<void> _recordAndClose() async {
    if (_saving) return;
    _saving = true;
    await context.read<AppState>().completeSession(
      DateTime.now(),
      routineId: widget.routine.id,
      title: widget.routine.title,
      durationSec: _durationSec,
      calories: _caloriesFor(context),
      intensity: _intensity,
      completion: _completionFraction,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) return _completionView();

    final progress = _step.durationSec == 0
        ? 0.0
        : 1 - (_remaining / _step.durationSec);
    final upcoming = _stepIndex < _total - 1
        ? widget.routine.steps[_stepIndex + 1]
        : null;

    return Scaffold(
      backgroundColor: widget.accent.withValues(alpha: 0.06),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(widget.routine.title),
        actions: [
          IconButton(
            tooltip: _tts.enabled ? 'Mute voice' : 'Unmute voice',
            icon: Icon(_tts.enabled ? Icons.volume_up : Icons.volume_off),
            onPressed: () => setState(() => _tts.enabled = !_tts.enabled),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_stepIndex + progress) / _total,
              color: widget.accent,
              backgroundColor: widget.accent.withValues(alpha: 0.15),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Step ${_stepIndex + 1} of $_total',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Chip(
                    label: Text(_step.focus),
                    backgroundColor: widget.accent.withValues(alpha: 0.12),
                    side: BorderSide.none,
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0.18, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                // Key by step so each new exercise animates onto the screen,
                // while the per-second countdown updates in place.
                child: _stepContent(progress, key: ValueKey(_stepIndex)),
              ),
            ),
            if (upcoming != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Next: ${upcoming.name}',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                ),
              ),
            _controls(),
            Gap.l,
          ],
        ),
      ),
    );
  }

  /// The animated per-step content: a full-width dark "stage" where the
  /// figure performs the move with the working muscles glowing red, the
  /// countdown overlaid, then name / weight / how-to below.
  Widget _stepContent(double progress, {required Key key}) {
    final groups = muscleGroupsFor(_step.focus);
    return SingleChildScrollView(
      key: key,
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Gap.s,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              height: 336,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const RadialGradient(
                  center: Alignment(0, -0.55),
                  radius: 1.3,
                  colors: [Color(0xFF2B3352), Color(0xFF141927)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Bundled 3D clip if one exists for this exercise, else the
                  // performing figure, else the muscle map.
                  Center(child: _stageVisual(groups)),
                  // Countdown overlay.
                  Positioned(
                    top: 14,
                    right: 14,
                    child: _timerRing(progress, 88, onStage: true),
                  ),
                  // Impact chip.
                  Positioned(
                    bottom: 14,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF453A).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFF453A).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            size: 15,
                            color: Color(0xFFFF6B5E),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            muscleLabel(groups),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFF8A7E),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Reps / metric chip.
                  Positioned(
                    bottom: 14,
                    right: 16,
                    child: Text(
                      _step.metricLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Gap.m,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              _step.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
          ),
          Gap.xs,
          if (_step.suggestedWeight != null && !_step.isRest)
            Text(
              'Weight: ${_step.suggestedWeight}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          Gap.xs,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Text(
              _step.instruction,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Picks the best visual for the stage: a bundled clip (GIF/WebP dropped in
  /// assets/exercise_media/), then the code-drawn figure, then the muscle map.
  Widget _stageVisual(Set<MuscleGroup> groups) {
    final media = MediaLibrary.lookup(_step.name);
    if (media != null) {
      // Clips usually have light backgrounds — frame them in a light card so
      // they sit cleanly on the dark stage.
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 44),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(media, fit: BoxFit.contain),
      );
    }
    if (_step.anim != MovementAnim.none) {
      return ExerciseAnimation(
        anim: _step.anim,
        highlighted: groups,
        size: 272,
      );
    }
    return BodyMap(
      highlighted: groups,
      accent: const Color(0xFFFF453A),
      size: 236,
    );
  }

  Widget _timerRing(double progress, double dim, {bool onStage = false}) {
    final ringColor = onStage ? const Color(0xFFFF6B45) : widget.accent;
    final numberColor = onStage ? Colors.white : widget.accent;
    return SizedBox(
      width: dim,
      height: dim,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (onStage)
            Container(
              width: dim,
              height: dim,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.35),
              ),
            ),
          SizedBox(
            width: dim,
            height: dim,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: onStage ? 6 : 10,
              color: ringColor,
              backgroundColor: ringColor.withValues(alpha: 0.2),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$_remaining',
                style: TextStyle(
                  fontSize: onStage ? 30 : 46,
                  fontWeight: FontWeight.w800,
                  color: numberColor,
                ),
              ),
              if (!onStage)
                Text(
                  _step.reps != null ? _step.metricLabel : 'seconds',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _controls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filledTonal(
          iconSize: 28,
          onPressed: _stepIndex == 0 ? null : _back,
          icon: const Icon(Icons.skip_previous_rounded),
        ),
        const SizedBox(width: 20),
        SizedBox(
          width: 84,
          height: 84,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: widget.accent,
              shape: const CircleBorder(),
              padding: EdgeInsets.zero,
            ),
            onPressed: _togglePause,
            child: Icon(
              _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 44,
            ),
          ),
        ),
        const SizedBox(width: 20),
        IconButton.filledTonal(
          iconSize: 28,
          onPressed: _skip,
          icon: const Icon(Icons.skip_next_rounded),
        ),
      ],
    );
  }

  Widget _completionView() {
    final state = context.watch<AppState>();
    final calories = _caloriesFor(context);
    final effectiveness = (_completionFraction * 100).round();
    final mins = (_durationSec / 60).ceil();

    // System back on the summary saves too — a finished workout should never
    // be silently discarded.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _recordAndClose();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Icon(
                  Icons.emoji_events_rounded,
                  size: 88,
                  color: widget.accent,
                ),
                Gap.m,
                const Text(
                  'Session complete! 🎉',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                Gap.xs,
                Text(
                  'You finished “${widget.routine.title}”.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Gap.l,
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _statChip('🔥 $calories', 'kcal burned'),
                    const SizedBox(width: 12),
                    _statChip('⏱ $mins', 'minutes'),
                    const SizedBox(width: 12),
                    _statChip('💪 $effectiveness%', 'effort'),
                  ],
                ),
                Gap.l,
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _statChip('🔥 ${state.streak}', 'day streak'),
                    const SizedBox(width: 12),
                    _statChip('✅ ${state.totalSessions + 1}', 'sessions'),
                  ],
                ),
                const Spacer(),
                Text(
                  'How did that feel?',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Gap.s,
                Wrap(
                  spacing: 8,
                  children: [
                    for (final opt in const [
                      ('easy', 'Too easy'),
                      ('just right', 'Just right'),
                      ('tough', 'Tough'),
                    ])
                      ChoiceChip(
                        label: Text(opt.$2),
                        selected: _intensity == opt.$1,
                        onSelected: (_) => setState(() => _intensity = opt.$1),
                      ),
                  ],
                ),
                Gap.l,
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: widget.accent),
                  onPressed: _recordAndClose,
                  child: const Text('Save & finish'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statChip(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
