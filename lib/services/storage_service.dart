import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/profile.dart';
import '../models/goal.dart';
import '../models/session_record.dart';
import '../models/weekly_plan.dart';
import '../models/care_reminders.dart';
import '../models/food_entry.dart';
import '../models/checkins.dart';

/// Thin wrapper over shared_preferences. Holds the profile, streak data and
/// reminder toggles. Swap for a proper DB later without touching the UI.
class StorageService {
  StorageService._(this._prefs);

  final SharedPreferences _prefs;

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  // ---- Profile ----
  static const _kProfile = 'profile_json';

  Profile? loadProfile() {
    final s = _prefs.getString(_kProfile);
    if (s == null) return null;
    try {
      return Profile.fromJson(s);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(Profile p) =>
      _prefs.setString(_kProfile, p.toJson());

  Future<void> clearProfile() => _prefs.remove(_kProfile);

  // ---- Streak / completed sessions ----
  static const _kStreak = 'streak_count';
  static const _kLastDay = 'streak_last_day'; // yyyy-mm-dd
  static const _kTotalSessions = 'total_sessions';

  int get streak => _prefs.getInt(_kStreak) ?? 0;
  int get totalSessions => _prefs.getInt(_kTotalSessions) ?? 0;

  /// The yyyy-mm-dd of the last recorded session, if any.
  String? get lastSessionDay => _prefs.getString(_kLastDay);

  /// Records a completed session for [today] (a date-only string yyyy-mm-dd,
  /// passed in so the caller controls the clock). Keeps a forgiving streak:
  /// same day = no change, next day = +1, longer gap = reset to 1.
  Future<void> recordSession(String today, String yesterday) async {
    await _prefs.setInt(_kTotalSessions, totalSessions + 1);
    final last = _prefs.getString(_kLastDay);
    if (last == today) return; // already counted today
    if (last == yesterday) {
      await _prefs.setInt(_kStreak, streak + 1);
    } else {
      await _prefs.setInt(_kStreak, 1);
    }
    await _prefs.setString(_kLastDay, today);
  }

  // ---- Reminder toggles ----
  bool reminderEnabled(String key) => _prefs.getBool('reminder_$key') ?? false;
  Future<void> setReminderEnabled(String key, bool value) =>
      _prefs.setBool('reminder_$key', value);

  int reminderHour(String key, int fallback) =>
      _prefs.getInt('reminder_${key}_h') ?? fallback;
  int reminderMinute(String key, int fallback) =>
      _prefs.getInt('reminder_${key}_m') ?? fallback;

  Future<void> setReminderTime(String key, int hour, int minute) async {
    await _prefs.setInt('reminder_${key}_h', hour);
    await _prefs.setInt('reminder_${key}_m', minute);
  }

  // ---- Step tracking ----
  // The step sensor reports a cumulative count since the last reboot, so we
  // store the day and the sensor value at the day's first reading (baseline)
  // and derive today's steps as (current - baseline).
  String? get stepDay => _prefs.getString('step_day');
  int get stepBaseline => _prefs.getInt('step_baseline') ?? 0;

  Future<void> setStepBaseline(String day, int baseline) async {
    await _prefs.setString('step_day', day);
    await _prefs.setInt('step_baseline', baseline);
  }

  int get stepGoal => _prefs.getInt('step_goal') ?? 8000;
  Future<void> setStepGoal(int goal) => _prefs.setInt('step_goal', goal);

  // ---- Goal ----
  static const _kGoal = 'goal_json';
  Goal? loadGoal() {
    final s = _prefs.getString(_kGoal);
    if (s == null) return null;
    try {
      return Goal.fromJson(s);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveGoal(Goal g) => _prefs.setString(_kGoal, g.toJson());
  Future<void> clearGoal() => _prefs.remove(_kGoal);

  // ---- Session history ----
  static const _kHistory = 'session_history';
  List<SessionRecord> loadHistory() {
    final s = _prefs.getString(_kHistory);
    if (s == null) return [];
    try {
      return SessionRecord.decodeList(s);
    } catch (_) {
      return [];
    }
  }

  Future<void> addSession(SessionRecord r) async {
    final list = loadHistory()..insert(0, r);
    // Keep history bounded.
    final trimmed = list.take(500).toList();
    await _prefs.setString(_kHistory, SessionRecord.encodeList(trimmed));
  }

  // ---- Weekly plan ----
  static const _kWeeklyPlan = 'weekly_plan_json';
  WeeklyPlan? loadWeeklyPlan() {
    final s = _prefs.getString(_kWeeklyPlan);
    if (s == null) return null;
    try {
      return WeeklyPlan.fromJson(s);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveWeeklyPlan(WeeklyPlan p) =>
      _prefs.setString(_kWeeklyPlan, p.toJson());
  Future<void> clearWeeklyPlan() => _prefs.remove(_kWeeklyPlan);

  // ---- Care reminders ----
  HydrationConfig loadHydration() {
    final s = _prefs.getString('hydration_json');
    if (s == null) return const HydrationConfig();
    try {
      return HydrationConfig.fromJson(s);
    } catch (_) {
      return const HydrationConfig();
    }
  }

  Future<void> saveHydration(HydrationConfig c) =>
      _prefs.setString('hydration_json', c.toJson());

  ScreenBreakConfig loadScreenBreak() {
    final s = _prefs.getString('screenbreak_json');
    if (s == null) return const ScreenBreakConfig();
    try {
      return ScreenBreakConfig.fromJson(s);
    } catch (_) {
      return const ScreenBreakConfig();
    }
  }

  Future<void> saveScreenBreak(ScreenBreakConfig c) =>
      _prefs.setString('screenbreak_json', c.toJson());

  PostureConfig loadPosture() {
    final s = _prefs.getString('posture_json');
    if (s == null) return const PostureConfig();
    try {
      return PostureConfig.fromJson(s);
    } catch (_) {
      return const PostureConfig();
    }
  }

  Future<void> savePosture(PostureConfig c) =>
      _prefs.setString('posture_json', c.toJson());

  List<Medicine> loadMedicines() {
    final s = _prefs.getString('medicines_json');
    if (s == null) return [];
    try {
      return Medicine.decodeList(s);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMedicines(List<Medicine> list) =>
      _prefs.setString('medicines_json', Medicine.encodeList(list));

  // ---- Food log ----
  List<FoodEntry> loadFoodLog() {
    final s = _prefs.getString('food_log_json');
    if (s == null) return [];
    try {
      return FoodEntry.decodeList(s);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFoodLog(List<FoodEntry> list) =>
      _prefs.setString('food_log_json', FoodEntry.encodeList(list));

  // ---- Check-ins (weight + mood) ----
  List<WeightEntry> loadWeightLog() {
    final s = _prefs.getString('weight_log_json');
    if (s == null) return [];
    try {
      return WeightEntry.decodeList(s);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveWeightLog(List<WeightEntry> list) =>
      _prefs.setString('weight_log_json', WeightEntry.encodeList(list));

  List<MoodEntry> loadMoodLog() {
    final s = _prefs.getString('mood_log_json');
    if (s == null) return [];
    try {
      return MoodEntry.decodeList(s);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMoodLog(List<MoodEntry> list) =>
      _prefs.setString('mood_log_json', MoodEntry.encodeList(list));

  // ---- Backup & restore ----
  //
  // Everything lives on-device, so a reinstall or a new phone would otherwise
  // lose months of logs. Values are type-tagged so ints, doubles and lists
  // round-trip exactly (plain JSON would turn 70.0 back into an int).
  static const backupVersion = 1;

  String exportJson() {
    final data = <String, dynamic>{};
    for (final key in _prefs.getKeys()) {
      final v = _prefs.get(key);
      final tagged = switch (v) {
        String s => {'t': 's', 'v': s},
        bool b => {'t': 'b', 'v': b},
        int i => {'t': 'i', 'v': i},
        double d => {'t': 'd', 'v': d},
        List<String> l => {'t': 'l', 'v': l},
        _ => null,
      };
      if (tagged != null) data[key] = tagged;
    }
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'vyayam',
      'version': backupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': data,
    });
  }

  /// Replaces all stored data with [raw]. Returns false if it isn't a valid
  /// Vyayam backup, leaving existing data untouched. The whole payload is
  /// validated and staged before anything is cleared, so a truncated or
  /// corrupted file can never wipe the device.
  Future<bool> importJson(String raw) async {
    Map<String, dynamic> parsed;
    try {
      parsed = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return false;
    }
    if (parsed['app'] != 'vyayam') return false;
    final version = parsed['version'];
    if (version is! num || version > backupVersion) return false;
    final data = parsed['data'];
    if (data is! Map || data.isEmpty) return false;

    // Stage every valid entry first.
    final staged = <Future<bool> Function()>[];
    var profileJson = '';
    for (final entry in data.entries) {
      final key = entry.key;
      final e = entry.value;
      if (key is! String || e is! Map) continue;
      final v = e['v'];
      switch (e['t']) {
        case 's':
          if (v is String) {
            if (key == _kProfile) profileJson = v;
            staged.add(() => _prefs.setString(key, v));
          }
        case 'b':
          if (v is bool) staged.add(() => _prefs.setBool(key, v));
        case 'i':
          if (v is num) staged.add(() => _prefs.setInt(key, v.toInt()));
        case 'd':
          if (v is num) staged.add(() => _prefs.setDouble(key, v.toDouble()));
        case 'l':
          if (v is List) {
            final list = v.map((x) => '$x').toList();
            staged.add(() => _prefs.setStringList(key, list));
          }
      }
    }
    if (staged.isEmpty) return false;
    // A backup whose profile doesn't parse would restore "successfully" and
    // then dump the user back into onboarding with everything else orphaned.
    if (profileJson.isNotEmpty) {
      try {
        Profile.fromJson(profileJson);
      } catch (_) {
        return false;
      }
    }

    await _prefs.clear();
    for (final write in staged) {
      await write();
    }
    return true;
  }

  Future<void> clearAll() => _prefs.clear();

  // ---- Games (Chirp buddy) ----
  int get chirpStars => _prefs.getInt('chirp_stars') ?? 0;
  Future<void> setChirpStars(int v) => _prefs.setInt('chirp_stars', v);

  int gameBest(String key) => _prefs.getInt('game_best_$key') ?? 0;
  Future<void> setGameBest(String key, int v) =>
      _prefs.setInt('game_best_$key', v);
}
