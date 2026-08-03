import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/routine.dart';

/// Body parts users can train directly. Everything in this library is
/// equipment-free — designed for home users (busy workers, homemakers)
/// starting from as little as 1 rep.
enum BodyPart { fullBody, legs, core, chest, backShoulders, arms }

extension BodyPartInfo on BodyPart {
  String get label => switch (this) {
    BodyPart.fullBody => 'Full body',
    BodyPart.legs => 'Legs',
    BodyPart.core => 'Core',
    BodyPart.chest => 'Chest',
    BodyPart.backShoulders => 'Back & shoulders',
    BodyPart.arms => 'Arms',
  };

  IconData get icon => switch (this) {
    BodyPart.fullBody => Icons.bolt_rounded,
    BodyPart.legs => Icons.directions_run_rounded,
    BodyPart.core => Icons.center_focus_strong_rounded,
    BodyPart.chest => Icons.favorite_rounded,
    BodyPart.backShoulders => Icons.rowing_rounded,
    BodyPart.arms => Icons.sports_mma_rounded,
  };
}

/// One equipment-free exercise. [timed] moves are held/performed for seconds
/// (plank, wall sit); the rest are rep-based and can start from 1 rep.
class LibraryExercise {
  final String name;
  final String instruction;
  final BodyPart part;
  final String focus; // shown on the impact chip / muscle map
  final MovementAnim anim;
  final double met;
  final bool timed;

  const LibraryExercise({
    required this.name,
    required this.instruction,
    required this.part,
    required this.focus,
    required this.anim,
    this.met = 4.0,
    this.timed = false,
  });
}

class ExerciseLibrary {
  ExerciseLibrary._();

  static const List<LibraryExercise> all = [
    // ---- Full body ----
    LibraryExercise(
      name: 'March in place',
      instruction: 'Lift the knees, swing the arms. Easy pace is fine.',
      part: BodyPart.fullBody,
      focus: 'Full body',
      anim: MovementAnim.march,
      met: 4.0,
    ),
    LibraryExercise(
      name: 'High knees',
      instruction: 'Knees to hip height, quick light feet.',
      part: BodyPart.fullBody,
      focus: 'Full body',
      anim: MovementAnim.march,
      met: 7.0,
    ),
    LibraryExercise(
      name: 'Jumping jacks',
      instruction: 'Jump feet wide as arms rise, back in as they fall.',
      part: BodyPart.fullBody,
      focus: 'Full body',
      anim: MovementAnim.standingArms,
      met: 7.5,
    ),
    LibraryExercise(
      name: 'Burpees',
      instruction: 'Down to the floor, back up, small jump. Go your pace.',
      part: BodyPart.fullBody,
      focus: 'Full body',
      anim: MovementAnim.pushUp,
      met: 8.5,
    ),

    // ---- Legs ----
    LibraryExercise(
      name: 'Bodyweight squats',
      instruction: 'Sit back into the hips, chest tall, knees over toes.',
      part: BodyPart.legs,
      focus: 'Legs & glutes',
      anim: MovementAnim.squat,
      met: 5.5,
    ),
    LibraryExercise(
      name: 'Lunges',
      instruction: 'Step forward, drop the back knee, push back up.',
      part: BodyPart.legs,
      focus: 'Quads & glutes',
      anim: MovementAnim.squat,
      met: 5.5,
    ),
    LibraryExercise(
      name: 'Calf raises',
      instruction: 'Rise onto the toes, lower slowly. Hold a wall if needed.',
      part: BodyPart.legs,
      focus: 'Legs',
      anim: MovementAnim.standingArms,
      met: 3.5,
    ),
    LibraryExercise(
      name: 'Glute bridges',
      instruction: 'On your back, drive hips up, squeeze at the top.',
      part: BodyPart.legs,
      focus: 'Glutes & hamstrings',
      anim: MovementAnim.bridge,
      met: 4.0,
    ),
    LibraryExercise(
      name: 'Wall sit',
      instruction: 'Back flat on the wall, thighs parallel. Breathe.',
      part: BodyPart.legs,
      focus: 'Legs',
      anim: MovementAnim.squat,
      met: 4.0,
      timed: true,
    ),
    LibraryExercise(
      name: 'Side lunges',
      instruction: 'Step wide to one side, sit into that hip, push back.',
      part: BodyPart.legs,
      focus: 'Legs & glutes',
      anim: MovementAnim.squat,
      met: 5.0,
    ),

    // ---- Core ----
    LibraryExercise(
      name: 'Crunches',
      instruction: 'Curl the ribs toward the hips, chin off the chest.',
      part: BodyPart.core,
      focus: 'Upper abs',
      anim: MovementAnim.crunch,
      met: 3.8,
    ),
    LibraryExercise(
      name: 'Plank hold',
      instruction: 'Straight line head to heels, brace the belly.',
      part: BodyPart.core,
      focus: 'Core',
      anim: MovementAnim.plank,
      met: 3.8,
      timed: true,
    ),
    LibraryExercise(
      name: 'Leg raises',
      instruction: 'Lower the legs slowly, keep the lower back down.',
      part: BodyPart.core,
      focus: 'Lower abs',
      anim: MovementAnim.crunch,
      met: 3.8,
    ),
    LibraryExercise(
      name: 'Bicycle crunches',
      instruction: 'Elbow to opposite knee, twist through the waist.',
      part: BodyPart.core,
      focus: 'Obliques',
      anim: MovementAnim.crunch,
      met: 4.5,
    ),
    LibraryExercise(
      name: 'Mountain climbers',
      instruction: 'In plank, drive the knees in fast, hips low.',
      part: BodyPart.core,
      focus: 'Core',
      anim: MovementAnim.plank,
      met: 8.0,
    ),
    LibraryExercise(
      name: 'Side plank',
      instruction: 'Stack the hips and lift them high. Switch sides next set.',
      part: BodyPart.core,
      focus: 'Obliques',
      anim: MovementAnim.plank,
      met: 3.5,
      timed: true,
    ),

    // ---- Chest ----
    LibraryExercise(
      name: 'Wall push-ups',
      instruction:
          'Hands on the wall, body straight, bend and press. The gentlest start.',
      part: BodyPart.chest,
      focus: 'Chest & triceps',
      anim: MovementAnim.pushUp,
      met: 3.5,
    ),
    LibraryExercise(
      name: 'Knee push-ups',
      instruction: 'From the knees, lower with control, elbows about 45°.',
      part: BodyPart.chest,
      focus: 'Chest & triceps',
      anim: MovementAnim.pushUp,
      met: 5.0,
    ),
    LibraryExercise(
      name: 'Push-ups',
      instruction: 'Full plank position, lower the chest, press up strong.',
      part: BodyPart.chest,
      focus: 'Chest & triceps',
      anim: MovementAnim.pushUp,
      met: 6.5,
    ),
    LibraryExercise(
      name: 'Incline push-ups',
      instruction: 'Hands on a table or sofa arm — easier than the floor.',
      part: BodyPart.chest,
      focus: 'Chest & triceps',
      anim: MovementAnim.pushUp,
      met: 4.5,
    ),

    // ---- Back & shoulders ----
    LibraryExercise(
      name: 'Superman hold',
      instruction: 'On your belly, lift chest and legs, squeeze the back.',
      part: BodyPart.backShoulders,
      focus: 'Lower back',
      anim: MovementAnim.plank,
      met: 3.5,
      timed: true,
    ),
    LibraryExercise(
      name: 'Bird-dog',
      instruction: 'On all fours, reach opposite arm and leg, stay steady.',
      part: BodyPart.backShoulders,
      focus: 'Back & core',
      anim: MovementAnim.catCow,
      met: 3.5,
    ),
    LibraryExercise(
      name: 'Pike push-ups',
      instruction: 'Hips high like a tent, lower the head between the hands.',
      part: BodyPart.backShoulders,
      focus: 'Shoulders',
      anim: MovementAnim.pushUp,
      met: 5.5,
    ),
    LibraryExercise(
      name: 'Arm circles',
      instruction: 'Big slow circles forward, then backward.',
      part: BodyPart.backShoulders,
      focus: 'Shoulders',
      anim: MovementAnim.standingArms,
      met: 3.0,
    ),
    LibraryExercise(
      name: 'Cat-cow',
      instruction: 'On all fours, arch the spine up, then dip it down slowly.',
      part: BodyPart.backShoulders,
      focus: 'Spine',
      anim: MovementAnim.catCow,
      met: 2.5,
    ),

    // ---- Arms ----
    LibraryExercise(
      name: 'Triceps dips',
      instruction: 'Hands on a sturdy chair, lower the hips, press back up.',
      part: BodyPart.arms,
      focus: 'Triceps',
      anim: MovementAnim.standingArms,
      met: 5.0,
    ),
    LibraryExercise(
      name: 'Diamond push-ups',
      instruction: 'Hands close in a diamond — from knees is perfect.',
      part: BodyPart.arms,
      focus: 'Triceps',
      anim: MovementAnim.pushUp,
      met: 6.0,
    ),
    LibraryExercise(
      name: 'Plank shoulder taps',
      instruction: 'In plank, tap opposite shoulder without swaying hips.',
      part: BodyPart.arms,
      focus: 'Arms & core',
      anim: MovementAnim.plank,
      met: 4.5,
    ),
    LibraryExercise(
      name: 'Wall push-up hold',
      instruction: 'Hold halfway down against the wall. Feel the arms work.',
      part: BodyPart.arms,
      focus: 'Arms',
      anim: MovementAnim.pushUp,
      met: 3.0,
      timed: true,
    ),
  ];

  static List<LibraryExercise> byPart(BodyPart part) =>
      all.where((e) => e.part == part).toList();

  static LibraryExercise? byName(String name) {
    for (final e in all) {
      if (e.name == name) return e;
    }
    return null;
  }

  /// A quick single-exercise session: sets become separate steps with short
  /// rests, so "3 sets of 1 push-up" is a real, guided session.
  static Routine quickRoutine(
    LibraryExercise e, {
    int reps = 5,
    int sets = 1,
    int seconds = 20,
  }) {
    final steps = <ExerciseStep>[];
    for (var i = 1; i <= sets; i++) {
      steps.add(
        ExerciseStep(
          name: sets > 1 ? '${e.name} — set $i of $sets' : e.name,
          instruction: e.instruction,
          focus: e.focus,
          reps: e.timed ? null : reps,
          durationSec: e.timed ? seconds : math.max(15, reps * 4),
          anim: e.anim,
          metOverride: e.met,
        ),
      );
      if (i < sets) steps.add(const ExerciseStep.rest(durationSec: 20));
    }
    return Routine(
      id: 'quick_${e.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}',
      title: e.name,
      subtitle: 'Quick session • ${e.part.label} • no equipment',
      difficulty: Difficulty.beginner,
      icon: e.part.icon,
      muscleFocus: e.part.label,
      steps: steps,
    );
  }

  /// Builds a session for a planned day: warm-up + moves for the body part +
  /// cool-down, sized to [minutes]. Beginner-friendly reps throughout.
  static Routine plannedRoutine(BodyPart part, int minutes) {
    final pool = part == BodyPart.fullBody
        ? all.where((e) => e.part == BodyPart.fullBody).toList()
        : byPart(part);
    // ~65s per move incl. transition; keep 80s for warm-up + cool-down.
    final moveCount = ((minutes * 60 - 80) / 65).round().clamp(2, 8);

    final steps = <ExerciseStep>[
      const ExerciseStep(
        name: 'March in place',
        instruction: 'Gentle warm-up — get the blood moving.',
        focus: 'Warm-up',
        durationSec: 40,
        anim: MovementAnim.march,
      ),
    ];
    for (var i = 0; i < moveCount; i++) {
      final e = pool[i % pool.length];
      steps.add(
        ExerciseStep(
          name: e.name,
          instruction: e.instruction,
          focus: e.focus,
          reps: e.timed ? null : 6,
          durationSec: e.timed ? 20 : 30,
          anim: e.anim,
          metOverride: e.met,
        ),
      );
      if (i < moveCount - 1) {
        steps.add(const ExerciseStep.rest(durationSec: 15));
      }
    }
    steps.add(
      const ExerciseStep(
        name: 'Cool-down stretch',
        instruction: 'Slow breaths, ease everything out. Well done.',
        focus: 'Recovery',
        durationSec: 40,
        anim: MovementAnim.forwardFold,
      ),
    );

    return Routine(
      id: 'plan_${part.name}',
      title: '${part.label} session',
      subtitle: '$minutes min • no equipment • your plan',
      difficulty: Difficulty.beginner,
      icon: part.icon,
      muscleFocus: part.label,
      steps: steps,
    );
  }
}
