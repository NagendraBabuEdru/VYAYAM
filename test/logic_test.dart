import 'package:flutter_test/flutter_test.dart';
import 'package:vyayam/data/exercise_library.dart';
import 'package:vyayam/data/recipe_data.dart';
import 'package:vyayam/data/routine_data.dart';
import 'package:vyayam/models/equipment.dart';
import 'package:vyayam/providers/step_tracker.dart';
import 'package:vyayam/services/media_library.dart';
import 'package:vyayam/widgets/body_map.dart';

void main() {
  group('Step calories', () {
    test('nothing below the 2000-step daily-living baseline', () {
      expect(StepTracker.stepCalories(70, 0), 0);
      expect(StepTracker.stepCalories(70, 1999), 0);
      expect(StepTracker.stepCalories(70, 2000), 0);
    });

    test('scales with steps and weight', () {
      final at70 = StepTracker.stepCalories(70, 10000);
      expect(at70, (8000 * 0.00076 * 0.53 * 70).round());
      expect(StepTracker.stepCalories(90, 10000), greaterThan(at70));
    });
  });

  group('MediaLibrary slugs', () {
    test('lowercase, punctuation → underscores', () {
      expect(MediaLibrary.slug('Knee push-ups'), 'knee_push_ups');
      expect(MediaLibrary.slug('Cat-cow'), 'cat_cow');
      expect(MediaLibrary.slug('Bodyweight squats'), 'bodyweight_squats');
      expect(MediaLibrary.slug('  Plank hold!  '), 'plank_hold');
    });
  });

  group('Muscle mapping', () {
    test('focus text maps to the right groups', () {
      expect(muscleGroupsFor('Chest & triceps'), {
        MuscleGroup.chest,
        MuscleGroup.arms,
      });
      expect(muscleGroupsFor('Legs & glutes'), {MuscleGroup.legs});
      expect(muscleGroupsFor('Warm-up'), {MuscleGroup.fullBody});
      expect(muscleGroupsFor('Obliques'), {MuscleGroup.core});
      expect(muscleGroupsFor('Spine'), {MuscleGroup.back});
      expect(muscleGroupsFor('Something unknown'), {MuscleGroup.fullBody});
    });

    test('labels join nicely', () {
      expect(muscleLabel({MuscleGroup.fullBody}), 'Full body');
      expect(
        muscleLabel({MuscleGroup.chest, MuscleGroup.arms}),
        contains('Chest'),
      );
    });
  });

  group('ExerciseLibrary', () {
    test('every body part has exercises, all equipment-free', () {
      for (final part in BodyPart.values) {
        expect(
          ExerciseLibrary.byPart(part),
          isNotEmpty,
          reason: '${part.label} should have exercises',
        );
      }
    });

    test('quick routine: sets become steps with rests between', () {
      final e = ExerciseLibrary.byName('Bodyweight squats')!;
      final r = ExerciseLibrary.quickRoutine(e, reps: 1, sets: 3);
      // 3 work steps + 2 rests
      expect(r.steps.length, 5);
      expect(r.steps.where((s) => s.isRest).length, 2);
      expect(r.steps.first.reps, 1);
      // 1 rep still gets a workable window (min 15s)
      expect(r.steps.first.durationSec, greaterThanOrEqualTo(15));
      expect(r.steps.first.name, contains('set 1 of 3'));
    });

    test('quick routine: timed exercise uses seconds', () {
      final e = ExerciseLibrary.byName('Plank hold')!;
      final r = ExerciseLibrary.quickRoutine(e, seconds: 30, sets: 1);
      expect(r.steps.single.reps, isNull);
      expect(r.steps.single.durationSec, 30);
    });

    test('planned routine scales moves to minutes with warm-up/cool-down', () {
      final short = ExerciseLibrary.plannedRoutine(BodyPart.legs, 5);
      final long = ExerciseLibrary.plannedRoutine(BodyPart.legs, 30);
      expect(short.steps.first.focus, 'Warm-up');
      expect(short.steps.last.focus, 'Recovery');
      expect(long.activeMoves, greaterThan(short.activeMoves));
      // Move count is clamped 2..8 (plus warm-up and cool-down).
      expect(long.activeMoves - 2, lessThanOrEqualTo(8));
    });
  });

  group('Seed data sanity', () {
    test('all routines have at least one active move and valid steps', () {
      for (final r in RoutineData.all) {
        expect(r.activeMoves, greaterThan(0), reason: r.id);
        expect(r.totalSeconds, greaterThan(0), reason: r.id);
        for (final s in r.steps) {
          expect(s.durationSec, greaterThan(0), reason: '${r.id}/${s.name}');
        }
      }
    });

    test('routine ids are unique', () {
      final ids = RoutineData.all.map((r) => r.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('byId falls back safely', () {
      expect(
        RoutineData.byId('does_not_exist').id,
        RoutineData.workouts.first.id,
      );
      expect(RoutineData.byId('core_crusher').id, 'core_crusher');
    });

    test('recipes are complete and plausible', () {
      for (final r in RecipeData.all) {
        expect(r.ingredients, isNotEmpty, reason: r.name);
        expect(r.steps, isNotEmpty, reason: r.name);
        expect(r.kcal, inInclusiveRange(50, 900), reason: r.name);
        expect(r.proteinG, inInclusiveRange(0, 60), reason: r.name);
        expect(r.goodFor, isNotEmpty, reason: r.name);
      }
    });

    test('every meal type has veg options', () {
      for (final meal in MealType.values) {
        final veg = RecipeData.all.where((r) => r.meal == meal && r.veg);
        expect(veg, isNotEmpty, reason: meal.label);
      }
    });

    test('meal budget shares are sane fractions', () {
      for (final m in MealType.values) {
        expect(m.budgetShare, inInclusiveRange(0.05, 0.4));
      }
    });

    test('weight-gated routines require dumbbells', () {
      final backDay = RoutineData.workouts.firstWhere(
        (r) => r.id == 'back_shoulders',
      );
      expect(backDay.requires, Equipment.dumbbells);
    });
  });
}
