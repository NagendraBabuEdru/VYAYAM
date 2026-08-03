import 'package:flutter/material.dart';
import 'equipment.dart';

/// Which code-drawn movement animation to show for a step. `none` falls back
/// to the anatomical muscle map.
enum MovementAnim {
  none,
  march,
  squat,
  pushUp,
  plank,
  catCow,
  bridge,
  crunch,
  standingArms,
  forwardFold,
}

extension MovementMet on MovementAnim {
  /// Default metabolic-equivalent (MET) for calorie estimation.
  double get defaultMet => switch (this) {
    MovementAnim.march => 4.0,
    MovementAnim.squat => 5.5,
    MovementAnim.pushUp => 6.0,
    MovementAnim.plank => 3.8,
    MovementAnim.catCow => 2.5,
    MovementAnim.bridge => 4.0,
    MovementAnim.crunch => 3.8,
    MovementAnim.standingArms => 5.0,
    MovementAnim.forwardFold => 2.5,
    MovementAnim.none => 4.0,
  };
}

/// A single step in a guided routine.
class ExerciseStep {
  final String name;
  final String instruction;
  final String focus; // primary muscle / body area
  final int durationSec;
  final int? reps;
  final int? sets;
  final String? suggestedWeight; // e.g. "Bodyweight", "5–8 kg"
  final bool isRest;
  final MovementAnim anim;
  final double? metOverride;
  final bool usesWeight; // burns more when the user has weights

  const ExerciseStep({
    required this.name,
    required this.instruction,
    required this.focus,
    int? durationSec,
    this.reps,
    this.sets,
    this.suggestedWeight,
    this.isRest = false,
    this.anim = MovementAnim.none,
    this.metOverride,
    this.usesWeight = false,
  }) : durationSec =
           durationSec ??
           // Rep steps get time to actually do the promised work (~4s a rep,
           // all sets) — a flat 30s default contradicted the voice cue's
           // "3 sets of 15 reps" and undercounted duration and calories.
           (reps == null ? 30 : reps * (sets ?? 1) * 4);

  const ExerciseStep.rest({this.durationSec = 15})
    : name = 'Rest',
      instruction = 'Breathe. Shake it out and get ready for the next move.',
      focus = 'Recovery',
      reps = null,
      sets = null,
      suggestedWeight = null,
      isRest = true,
      anim = MovementAnim.none,
      metOverride = null,
      usesWeight = false;

  double get met => metOverride ?? (isRest ? 1.3 : anim.defaultMet);

  /// What the voice guide says when this step begins.
  String get voiceCue {
    if (isRest) return 'Rest. $durationSec seconds. Breathe.';
    if (reps != null) {
      final setPart = (sets != null && sets! > 1) ? '$sets sets of ' : '';
      return '$name. $setPart$reps reps. $instruction';
    }
    return '$name. Hold for $durationSec seconds. $instruction';
  }

  String get metricLabel {
    if (isRest) return '${durationSec}s';
    if (reps != null) {
      final setPart = (sets != null && sets! > 1) ? '${sets!} × ' : '';
      return '$setPart$reps reps';
    }
    return '${durationSec}s';
  }
}

enum Difficulty { beginner, intermediate, advanced }

/// A complete guided routine (workout or yoga flow).
class Routine {
  final String id;
  final String title;
  final String subtitle;
  final Difficulty difficulty;
  final IconData icon;
  final List<ExerciseStep> steps;
  final String muscleFocus; // e.g. "Legs", "Chest & arms", "Core"
  final Equipment requires; // minimum equipment needed

  const Routine({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.difficulty,
    required this.icon,
    required this.steps,
    this.muscleFocus = 'Full body',
    this.requires = Equipment.bodyweight,
  });

  int get totalSeconds => steps.fold(0, (sum, s) => sum + s.durationSec);

  int get activeMoves => steps.where((s) => !s.isRest).length;

  String get durationLabel =>
      '${(totalSeconds / 60).round().clamp(1, 999)} min';

  /// Estimated calories for [weightKg], scaled by an intensity multiplier and
  /// whether the user is adding external weight to weighted moves.
  int estimatedCalories(
    double weightKg, {
    double intensity = 1.0,
    bool hasWeights = false,
  }) {
    double kcal = 0;
    for (final s in steps) {
      final met = s.met * (s.usesWeight && hasWeights ? 1.2 : 1.0);
      kcal += met * weightKg * (s.durationSec / 3600.0);
    }
    return (kcal * intensity).round();
  }
}

extension DifficultyLabel on Difficulty {
  String get label => switch (this) {
    Difficulty.beginner => 'Beginner',
    Difficulty.intermediate => 'Intermediate',
    Difficulty.advanced => 'Advanced',
  };
}
