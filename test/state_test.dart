import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyayam/models/food_entry.dart';
import 'package:vyayam/models/goal.dart';
import 'package:vyayam/models/profile.dart';
import 'package:vyayam/models/weekly_plan.dart';
import 'package:vyayam/providers/app_state.dart';
import 'package:vyayam/services/notification_service.dart';
import 'package:vyayam/services/storage_service.dart';

Profile _profile({double weightKg = 70}) => Profile(
  name: 'Ravi',
  ageGroup: AgeGroup.youthAdult,
  gender: Gender.male,
  goal: FitnessGoal.stayFit,
  activity: ActivityLevel.light,
  age: 28,
  heightCm: 172,
  weightKg: weightKg,
);

Future<AppState> _freshState() async {
  SharedPreferences.setMockInitialValues({});
  final storage = await StorageService.init();
  // NotificationService is never init()ed in tests, so scheduling no-ops.
  return AppState(storage, NotificationService());
}

Future<void> _logSession(
  AppState state,
  DateTime when, {
  int calories = 50,
  int durationSec = 300,
}) {
  return state.completeSession(
    when,
    routineId: 'r',
    title: 'Test',
    durationSec: durationSec,
    calories: calories,
    intensity: 'just right',
    completion: 1.0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Streaks', () {
    test('same-day sessions count once for the streak', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      await storage.recordSession('2026-07-13', '2026-07-12');
      await storage.recordSession('2026-07-13', '2026-07-12');
      expect(storage.streak, 1);
      expect(storage.totalSessions, 2);
    });

    test('consecutive days grow the streak; a gap resets it', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      await storage.recordSession('2026-07-10', '2026-07-09');
      await storage.recordSession('2026-07-11', '2026-07-10');
      await storage.recordSession('2026-07-12', '2026-07-11');
      expect(storage.streak, 3);
      await storage.recordSession('2026-07-20', '2026-07-19'); // gap
      expect(storage.streak, 1);
    });

    test(
      'a broken streak reads as 0 without waiting for the next session',
      () async {
        // Stored streak of 5 whose last session is long past.
        SharedPreferences.setMockInitialValues({
          'streak_count': 5,
          'streak_last_day': '2020-01-01',
        });
        final storage = await StorageService.init();
        final state = AppState(storage, NotificationService());
        expect(storage.streak, 5); // raw stored value
        expect(state.streak, 0); // but the user sees the truth

        // A session today makes it live again.
        await _logSession(state, DateTime.now());
        expect(state.streak, 1);
      },
    );
  });

  group('Step baseline', () {
    test('per-day baseline maths', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      expect(storage.stepDay, isNull);
      await storage.setStepBaseline('2026-07-13', 5000);
      expect(storage.stepDay, '2026-07-13');
      expect(storage.stepBaseline, 5000);
    });
  });

  group('AppState: profile & onboarding', () {
    test('starts un-onboarded; saving a profile flips it', () async {
      final state = await _freshState();
      expect(state.isOnboarded, isFalse);
      await state.saveProfile(_profile());
      expect(state.isOnboarded, isTrue);
      expect(state.profile!.name, 'Ravi');
    });
  });

  group('AppState: sessions & goals', () {
    test(
      'history records sessions; workoutCaloriesToday sums today only',
      () async {
        final state = await _freshState();
        final now = DateTime(2026, 7, 13, 18);
        await _logSession(state, now, calories: 80);
        await _logSession(
          state,
          now.subtract(const Duration(days: 1)),
          calories: 999,
        );
        expect(state.history.length, 2);
        expect(state.workoutCaloriesToday(now), 80);
      },
    );

    test('goal progress per metric', () async {
      final state = await _freshState();
      final start = DateTime(2026, 7, 1);
      final now = DateTime(2026, 7, 13, 20);
      await _logSession(
        state,
        DateTime(2026, 7, 10),
        calories: 100,
        durationSec: 600,
      );
      await _logSession(
        state,
        DateTime(2026, 7, 12),
        calories: 150,
        durationSec: 900,
      );

      await state.setGoal(
        Goal(
          metric: GoalMetric.sessions,
          target: 30,
          durationDays: 30,
          startDate: start,
        ),
      );
      expect(state.goalProgressValue(now), 2.0);

      await state.setGoal(
        Goal(
          metric: GoalMetric.calories,
          target: 5000,
          durationDays: 30,
          startDate: start,
        ),
      );
      expect(state.goalProgressValue(now), 250.0);

      await state.setGoal(
        Goal(
          metric: GoalMetric.minutes,
          target: 600,
          durationDays: 30,
          startDate: start,
        ),
      );
      expect(state.goalProgressValue(now), 25.0);
    });

    test('totalsSince aggregates the window', () async {
      final state = await _freshState();
      await _logSession(
        state,
        DateTime(2026, 7, 12),
        calories: 60,
        durationSec: 300,
      );
      await _logSession(
        state,
        DateTime(2026, 6, 1),
        calories: 500,
        durationSec: 3000,
      ); // outside window
      final t = state.totalsSince(DateTime(2026, 7, 6));
      expect(t.sessions, 1);
      expect(t.calories, 60);
      expect(t.minutes, 5);
    });
  });

  group('AppState: food log', () {
    test('add/remove and eatenToday', () async {
      final state = await _freshState();
      final now = DateTime(2026, 7, 13, 13);
      await state.addFood(
        FoodEntry(id: 1, name: 'Poha', kcal: 280, proteinG: 6, date: now),
      );
      await state.addFood(
        FoodEntry(
          id: 2,
          name: 'Yesterday',
          kcal: 999,
          proteinG: 1,
          date: now.subtract(const Duration(days: 1)),
        ),
      );
      final eaten = state.eatenToday(now);
      expect(eaten.kcal, 280);
      expect(eaten.protein, 6);
      await state.removeFood(1);
      expect(state.eatenToday(now).kcal, 0);
      expect(state.foodLog.length, 1); // yesterday's stays
    });

    test(
      'colliding ids are reassigned so remove deletes exactly one entry',
      () async {
        final state = await _freshState();
        final now = DateTime(2026, 7, 13, 13);
        await state.addFood(
          FoodEntry(id: 7, name: 'Idli', kcal: 120, proteinG: 4, date: now),
        );
        await state.addFood(
          FoodEntry(id: 7, name: 'Dosa', kcal: 180, proteinG: 5, date: now),
        );
        expect(state.foodLog.map((e) => e.id).toSet().length, 2);
        await state.removeFood(7);
        expect(state.foodLog.length, 1);
      },
    );
  });

  group('AppState: check-ins', () {
    test('addWeight logs and updates profile weight', () async {
      final state = await _freshState();
      await state.saveProfile(_profile(weightKg: 70));
      await state.addWeight(68.5, DateTime(2026, 7, 13));
      expect(state.weightLog.first.kg, 68.5);
      expect(state.profile!.weightKg, 68.5);
    });

    test('mood: one entry per day, re-tap replaces', () async {
      final state = await _freshState();
      final now = DateTime(2026, 7, 13, 9);
      await state.setMood(1, now);
      await state.setMood(3, now.add(const Duration(hours: 5)));
      expect(state.moodLog.length, 1);
      expect(state.todayMood(now)!.level, 3);
      expect(state.todayMood(now.add(const Duration(days: 1))), isNull);
    });
  });

  group('AppState: weekly plan', () {
    test('todaysPlan matches weekday', () async {
      final state = await _freshState();
      final monday = DateTime(2026, 7, 13); // a Monday
      expect(monday.weekday, DateTime.monday);
      await state.saveWeeklyPlan(
        WeeklyPlan.generate(
          weekdays: [DateTime.monday, DateTime.friday],
          hour: 7,
          minute: 0,
          minutes: 10,
          now: monday,
        ),
      );
      expect(state.todaysPlan(monday), isNotNull);
      expect(state.todaysPlan(DateTime(2026, 7, 14)), isNull); // Tuesday
      await state.clearWeeklyPlan();
      expect(state.weeklyPlan, isNull);
    });
  });

  group('Care reminder persistence', () {
    test('configs persist through storage', () async {
      final state = await _freshState();
      await state.setHydration(
        state.hydration.copyWith(enabled: true, intervalHours: 3),
      );
      expect(state.hydration.enabled, isTrue);
      expect(state.hydration.intervalHours, 3);

      await state.setPosture(state.posture.copyWith(enabled: true));
      expect(state.posture.enabled, isTrue);
    });
  });
}
