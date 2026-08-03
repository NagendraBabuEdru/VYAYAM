import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyayam/models/profile.dart';
import 'package:vyayam/services/storage_service.dart';

Profile _profile() => Profile(
  name: 'Ravi',
  ageGroup: AgeGroup.youthAdult,
  gender: Gender.male,
  goal: FitnessGoal.buildMuscle,
  activity: ActivityLevel.light,
  age: 28,
  heightCm: 172,
  weightKg: 70.5,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Backup & restore', () {
    test('a backup restores everything onto a fresh device', () async {
      SharedPreferences.setMockInitialValues({});
      final phone1 = await StorageService.init();
      await phone1.saveProfile(_profile());
      await phone1.setStepGoal(9500);
      await phone1.setChirpStars(7);
      await phone1.setGameBest('nutri_match', 42);
      await phone1.setReminderEnabled('water', true);
      await phone1.setReminderTime('water', 6, 45);

      final backup = phone1.exportJson();
      expect(backup, contains('vyayam'));

      // A brand-new phone with nothing on it.
      SharedPreferences.setMockInitialValues({});
      final phone2 = await StorageService.init();
      expect(phone2.loadProfile(), isNull);

      expect(await phone2.importJson(backup), isTrue);

      final restored = phone2.loadProfile()!;
      expect(restored.name, 'Ravi');
      expect(restored.weightKg, 70.5); // double survives the round-trip
      expect(restored.goal, FitnessGoal.buildMuscle);
      expect(phone2.stepGoal, 9500);
      expect(phone2.chirpStars, 7);
      expect(phone2.gameBest('nutri_match'), 42);
      expect(phone2.reminderEnabled('water'), isTrue);
      expect(phone2.reminderHour('water', 0), 6);
      expect(phone2.reminderMinute('water', 0), 45);
    });

    test('junk is rejected and existing data is left untouched', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await StorageService.init();
      await s.saveProfile(_profile());
      await s.setStepGoal(7777);

      expect(await s.importJson('not json at all'), isFalse);
      expect(await s.importJson('{"app":"someotherapp","data":{}}'), isFalse);
      expect(await s.importJson('{"app":"vyayam"}'), isFalse); // no data block

      // Nothing was wiped by the failed restores.
      expect(s.stepGoal, 7777);
      expect(s.loadProfile()!.name, 'Ravi');
    });

    test('parseable-but-bad backups cannot wipe the device', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await StorageService.init();
      await s.saveProfile(_profile());
      await s.setStepGoal(7777);

      // Empty data block (e.g. a truncated file).
      expect(
        await s.importJson('{"app":"vyayam","version":1,"data":{}}'),
        isFalse,
      );
      // Backup from a future, incompatible app version.
      expect(
        await s.importJson(
          '{"app":"vyayam","version":99,"data":{"x":{"t":"i","v":1}}}',
        ),
        isFalse,
      );
      // A profile that can't be parsed back would strand the user in
      // onboarding with everything else orphaned.
      expect(
        await s.importJson(
          '{"app":"vyayam","version":1,"data":'
          '{"profile_json":{"t":"s","v":"{\\"nonsense\\":true}"}}}',
        ),
        isFalse,
      );

      expect(s.stepGoal, 7777);
      expect(s.loadProfile()!.name, 'Ravi');
    });

    test('clearAll wipes the device', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await StorageService.init();
      await s.saveProfile(_profile());
      await s.setChirpStars(3);

      await s.clearAll();

      expect(s.loadProfile(), isNull);
      expect(s.chirpStars, 0);
      expect(s.streak, 0);
    });
  });
}
