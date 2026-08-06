import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vyayam/models/profile.dart';
import 'package:vyayam/models/equipment.dart';
import 'package:vyayam/models/routine.dart';
import 'package:vyayam/models/goal.dart';
import 'package:vyayam/models/session_record.dart';
import 'package:vyayam/models/weekly_plan.dart';
import 'package:vyayam/models/care_reminders.dart';
import 'package:vyayam/models/food_entry.dart';
import 'package:vyayam/models/checkins.dart';
import 'package:vyayam/data/exercise_library.dart';

Profile testProfile({
  Gender gender = Gender.male,
  FitnessGoal goal = FitnessGoal.stayFit,
  ActivityLevel activity = ActivityLevel.sedentary,
  double weightKg = 70,
  Set<Equipment> equipment = const {Equipment.bodyweight},
}) => Profile(
  name: 'Test',
  ageGroup: AgeGroup.youthAdult,
  gender: gender,
  goal: goal,
  activity: activity,
  age: 25,
  heightCm: 175,
  weightKg: weightKg,
  equipment: equipment,
);

void main() {
  group('Profile math', () {
    test('BMR uses Mifflin-St Jeor per gender', () {
      final base = 10 * 70 + 6.25 * 175 - 5 * 25;
      expect(testProfile(gender: Gender.male).bmr, base + 5);
      expect(testProfile(gender: Gender.female).bmr, base - 161);
      expect(testProfile(gender: Gender.other).bmr, base - 78);
    });

    test('calorie target shifts with goal', () {
      final stay = testProfile(goal: FitnessGoal.stayFit).dailyCalorieTarget;
      final lose = testProfile(goal: FitnessGoal.loseFat).dailyCalorieTarget;
      final gain = testProfile(
        goal: FitnessGoal.buildMuscle,
      ).dailyCalorieTarget;
      expect(lose, stay - 400);
      expect(gain, stay + 300);
    });

    test('calorie target rises with activity level', () {
      final sedentary = testProfile(
        activity: ActivityLevel.sedentary,
      ).dailyCalorieTarget;
      final active = testProfile(
        activity: ActivityLevel.active,
      ).dailyCalorieTarget;
      expect(active, greaterThan(sedentary));
    });

    test('protein and water targets scale with weight', () {
      final p = testProfile(weightKg: 70);
      expect(p.proteinTargetG, (70 * 1.2).round()); // stayFit → 1.2 g/kg
      expect(p.waterTargetMl, 70 * 35);
      final gain = testProfile(weightKg: 70, goal: FitnessGoal.buildMuscle);
      expect(gain.proteinTargetG, (70 * 1.6).round());
    });

    test('hasWeights only for real weights', () {
      expect(testProfile().hasWeights, isFalse);
      expect(testProfile(equipment: {Equipment.yogaMat}).hasWeights, isFalse);
      expect(testProfile(equipment: {Equipment.dumbbells}).hasWeights, isTrue);
      expect(testProfile(equipment: {Equipment.kettlebell}).hasWeights, isTrue);
    });

    test('JSON round-trip preserves everything incl. equipment', () {
      final p = testProfile(
        gender: Gender.female,
        goal: FitnessGoal.loseFat,
        equipment: {Equipment.dumbbells, Equipment.yogaMat},
      );
      final back = Profile.fromJson(p.toJson());
      expect(back.name, p.name);
      expect(back.gender, p.gender);
      expect(back.goal, p.goal);
      expect(back.weightKg, p.weightKg);
      expect(back.equipment, p.equipment);
    });

    test('fromMap without equipment defaults to bodyweight', () {
      final map = testProfile().toMap()..remove('equipment');
      expect(Profile.fromMap(map).equipment, {Equipment.bodyweight});
    });
  });

  group('ExerciseStep & Routine', () {
    test('rest step has recovery voice cue and MET', () {
      const rest = ExerciseStep.rest(durationSec: 20);
      expect(rest.isRest, isTrue);
      expect(rest.met, 1.3);
      expect(rest.metricLabel, '20s');
      expect(rest.voiceCue, contains('Rest'));
    });

    test('rep step voice cue mentions sets and reps', () {
      const s = ExerciseStep(
        name: 'Squats',
        instruction: 'Go.',
        focus: 'Legs',
        reps: 12,
        sets: 3,
      );
      expect(s.voiceCue, contains('3 sets of 12 reps'));
      expect(s.metricLabel, '3 × 12 reps');
    });

    test('metOverride wins over animation default', () {
      const s = ExerciseStep(
        name: 'X',
        instruction: '',
        focus: '',
        anim: MovementAnim.squat,
        metOverride: 9.0,
      );
      expect(s.met, 9.0);
      const d = ExerciseStep(
        name: 'X',
        instruction: '',
        focus: '',
        anim: MovementAnim.squat,
      );
      expect(d.met, MovementAnim.squat.defaultMet);
    });

    test('estimatedCalories: MET × kg × hours, weights add 20%', () {
      const r = Routine(
        id: 't',
        title: 't',
        subtitle: '',
        difficulty: Difficulty.beginner,
        icon: Icons.circle,
        steps: [
          ExerciseStep(
            name: 'Work',
            instruction: '',
            focus: '',
            durationSec: 3600,
            metOverride: 6.0,
            usesWeight: true,
          ),
        ],
      );
      expect(r.estimatedCalories(70), (6.0 * 70).round()); // 420
      expect(
        r.estimatedCalories(70, hasWeights: true),
        (6.0 * 1.2 * 70).round(),
      ); // 504
      expect(r.estimatedCalories(70, intensity: 1.1), (6.0 * 70 * 1.1).round());
    });

    test(
      'rep steps get time for all promised sets; explicit duration wins',
      () {
        const s = ExerciseStep(
          name: 'Squats',
          instruction: '',
          focus: '',
          reps: 15,
          sets: 3,
        );
        expect(s.durationSec, 15 * 3 * 4); // ~4s a rep, all sets
        const single = ExerciseStep(
          name: 'Bridges',
          instruction: '',
          focus: '',
          reps: 20,
        );
        expect(single.durationSec, 20 * 4);
        const explicit = ExerciseStep(
          name: 'X',
          instruction: '',
          focus: '',
          reps: 10,
          durationSec: 45,
        );
        expect(explicit.durationSec, 45);
        const timed = ExerciseStep(name: 'Hold', instruction: '', focus: '');
        expect(timed.durationSec, 30); // timed default unchanged
      },
    );

    test('durationLabel never shows 0 min', () {
      const r = Routine(
        id: 't',
        title: 't',
        subtitle: '',
        difficulty: Difficulty.beginner,
        icon: Icons.circle,
        steps: [
          ExerciseStep(name: 'A', instruction: '', focus: '', durationSec: 20),
        ],
      );
      expect(r.durationLabel, '1 min');
    });

    test('duration and move counts skip rests', () {
      const r = Routine(
        id: 't',
        title: 't',
        subtitle: '',
        difficulty: Difficulty.beginner,
        icon: Icons.circle,
        steps: [
          ExerciseStep(name: 'A', instruction: '', focus: '', durationSec: 60),
          ExerciseStep.rest(durationSec: 30),
          ExerciseStep(name: 'B', instruction: '', focus: '', durationSec: 90),
        ],
      );
      expect(r.totalSeconds, 180);
      expect(r.activeMoves, 2);
      expect(r.durationLabel, '3 min');
    });
  });

  group('Goal', () {
    final start = DateTime(2026, 7, 1);
    final goal = Goal(
      metric: GoalMetric.sessions,
      target: 30,
      durationDays: 30,
      startDate: start,
    );

    test('pacing math', () {
      final mid = DateTime(2026, 7, 16); // day 15
      expect(goal.daysElapsed(mid), 15);
      expect(goal.daysLeft(mid), 15);
      expect(goal.expectedByNow(mid), 15.0);
      expect(goal.daysLeft(DateTime(2026, 9, 1)), 0); // past the end
    });

    test('JSON round-trip', () {
      final back = Goal.fromJson(goal.toJson());
      expect(back.metric, goal.metric);
      expect(back.target, goal.target);
      expect(back.durationDays, goal.durationDays);
      expect(back.startDate, goal.startDate);
    });
  });

  group('SessionRecord', () {
    test('encode/decode list round-trip', () {
      final list = [
        SessionRecord(
          routineId: 'a',
          title: 'A',
          date: DateTime(2026, 7, 10, 8, 30),
          durationSec: 300,
          calories: 55,
          intensity: 'tough',
          completion: 0.8,
        ),
      ];
      final back = SessionRecord.decodeList(SessionRecord.encodeList(list));
      expect(back.single.routineId, 'a');
      expect(back.single.calories, 55);
      expect(back.single.completion, 0.8);
    });
  });

  group('WeeklyPlan', () {
    test('generate rotates body parts over sorted days', () {
      final plan = WeeklyPlan.generate(
        weekdays: [5, 1, 3],
        hour: 7,
        minute: 30,
        minutes: 10,
        now: DateTime(2026, 7, 13),
      );
      expect(plan.days.map((d) => d.weekday), [1, 3, 5]);
      expect(plan.days[0].part, BodyPart.fullBody);
      expect(plan.days[1].part, BodyPart.legs);
      expect(plan.days[2].part, BodyPart.core);
      expect(plan.days.every((d) => d.hour == 7 && d.minutes == 10), isTrue);
    });

    test('forWeekday finds only planned days', () {
      final plan = WeeklyPlan.generate(
        weekdays: [2],
        hour: 6,
        minute: 0,
        minutes: 15,
        now: DateTime(2026, 7, 13),
      );
      expect(plan.forWeekday(2), isNotNull);
      expect(plan.forWeekday(4), isNull);
    });

    test('JSON round-trip', () {
      final plan = WeeklyPlan.generate(
        weekdays: [1, 4],
        hour: 18,
        minute: 15,
        minutes: 20,
        now: DateTime(2026, 7, 13),
      );
      final back = WeeklyPlan.fromJson(plan.toJson());
      expect(back.days.length, 2);
      expect(back.days[1].part, plan.days[1].part);
      expect(back.days[0].minute, 15);
    });
  });

  group('Care reminder configs', () {
    test('hydration slot times respect interval and window', () {
      const c = HydrationConfig(intervalHours: 2, startHour: 9, endHour: 21);
      expect(c.times().map((t) => t.hour), [9, 11, 13, 15, 17, 19, 21]);
    });

    test('hydration caps at maxSlots', () {
      const c = HydrationConfig(intervalHours: 1, startHour: 0, endHour: 23);
      expect(c.times().length, HydrationConfig.maxSlots);
    });

    test('screen break steps by minutes', () {
      const c = ScreenBreakConfig(
        intervalMinutes: 90,
        startHour: 9,
        endHour: 18,
      );
      final times = c.times();
      expect(times.first.hour, 9);
      expect(times[1].hour, 10);
      expect(times[1].minute, 30);
      expect(times.length, 7); // 9:00→18:00 every 90 min
    });

    test('posture slots offset to :30 to avoid clashing with water', () {
      const c = PostureConfig(intervalHours: 2, startHour: 9, endHour: 13);
      expect(c.times().every((t) => t.minute == 30), isTrue);
    });

    test('medicine notification ids are stable and disjoint', () {
      expect(Medicine.idFor(0, 0), 400);
      expect(Medicine.idFor(2, 1), 400 + 2 * 3 + 1);
      final ids = <int>{};
      for (var m = 0; m < Medicine.maxMedicines; m++) {
        for (var d = 0; d < Medicine.maxDoses; d++) {
          expect(ids.add(Medicine.idFor(m, d)), isTrue);
        }
      }
    });

    test('medicine list round-trip', () {
      final list = [
        const Medicine(
          name: 'Metformin',
          doses: [DoseTime(8, 0), DoseTime(20, 30)],
          alarmMode: true,
          voicePath: '/data/voice_notes/rec_1.m4a',
        ),
      ];
      final back = Medicine.decodeList(Medicine.encodeList(list));
      expect(back.single.name, 'Metformin');
      expect(back.single.doses[1].minute, 30);
      expect(back.single.alarmMode, isTrue);
      expect(back.single.voicePath, '/data/voice_notes/rec_1.m4a');
      // Data saved before alarm mode / voice notes existed defaults cleanly.
      final old = Medicine.decodeList('[{"name":"X","doses":[{"h":8,"m":0}]}]');
      expect(old.single.alarmMode, isFalse);
      expect(old.single.voicePath, isNull);
    });

    test('stored medicines with too many doses are capped at maxDoses', () {
      // e.g. hand-edited or future-version backup data.
      final back = Medicine.decodeList(
        '[{"name":"X","doses":[{"h":6,"m":0},{"h":10,"m":0},'
        '{"h":14,"m":0},{"h":18,"m":0},{"h":22,"m":0}]}]',
      );
      expect(back.single.doses.length, Medicine.maxDoses);
    });

    test('config JSON round-trips', () {
      const h = HydrationConfig(enabled: true, intervalHours: 3);
      expect(HydrationConfig.fromJson(h.toJson()).intervalHours, 3);
      const s = ScreenBreakConfig(enabled: true, intervalMinutes: 45);
      expect(ScreenBreakConfig.fromJson(s.toJson()).intervalMinutes, 45);
      const p = PostureConfig(enabled: true, endHour: 20);
      expect(PostureConfig.fromJson(p.toJson()).endHour, 20);
    });
  });

  group('FoodEntry & check-ins', () {
    test('food entry round-trip', () {
      final e = FoodEntry(
        id: 123,
        name: 'Poha',
        kcal: 280,
        proteinG: 6,
        date: DateTime(2026, 7, 13, 8),
      );
      final back = FoodEntry.decodeList(FoodEntry.encodeList([e])).single;
      expect(back.id, 123);
      expect(back.kcal, 280);
    });

    test('weight & mood round-trips', () {
      final w = WeightEntry(date: DateTime(2026, 7, 13), kg: 71.5);
      expect(
        WeightEntry.decodeList(WeightEntry.encodeList([w])).single.kg,
        71.5,
      );
      final m = MoodEntry(date: DateTime(2026, 7, 13), level: 3);
      final backM = MoodEntry.decodeList(MoodEntry.encodeList([m])).single;
      expect(backM.level, 3);
      expect(backM.emoji, '⚡');
    });

    test('isSameDay ignores time', () {
      expect(
        isSameDay(DateTime(2026, 7, 13, 1), DateTime(2026, 7, 13, 23)),
        isTrue,
      );
      expect(isSameDay(DateTime(2026, 7, 13), DateTime(2026, 7, 14)), isFalse);
    });
  });
}
