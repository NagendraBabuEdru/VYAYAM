import 'package:flutter/foundation.dart';
import '../data/basic_reminders.dart';
import '../data/exercise_library.dart';
import '../models/profile.dart';
import '../models/goal.dart';
import '../models/session_record.dart';
import '../models/weekly_plan.dart';
import '../models/care_reminders.dart';
import '../models/food_entry.dart';
import '../models/checkins.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/voice_alarm_service.dart';

/// Central app state: the profile, streak, and reminder configuration.
///
/// Screens read this via Provider. Kept as one class for the MVP; split per
/// pillar later if it grows.
class AppState extends ChangeNotifier {
  AppState(this._storage, this._notifications) {
    _profile = _storage.loadProfile();
  }

  final StorageService _storage;
  final NotificationService _notifications;

  Profile? _profile;
  Profile? get profile => _profile;
  bool get isOnboarded => _profile != null;

  static String _dayKey(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  /// The streak as the user should see it: a streak whose last session is
  /// older than yesterday is already broken, so show 0 rather than the stale
  /// stored count (which only updates on the next recorded session).
  int get streak {
    final s = _storage.streak;
    if (s == 0) return 0;
    final last = _storage.lastSessionDay;
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    return (last == _dayKey(now) || last == _dayKey(yesterday)) ? s : 0;
  }

  int get totalSessions => _storage.totalSessions;

  /// Reminder (re)scheduling runs in the background; serializing the runs
  /// keeps a fast on→off toggle from interleaving cancel and schedule calls
  /// and leaving stale notifications registered with the OS.
  Future<void> _reminderOps = Future.value();
  void _enqueueReminderOp(Future<void> Function() op) {
    _reminderOps = _reminderOps.then((_) => op());
  }

  Future<void> saveProfile(Profile p) async {
    await _storage.saveProfile(p);
    _profile = p;
    notifyListeners();
  }

  Future<void> resetProfile() async {
    await _storage.clearProfile();
    _profile = null;
    notifyListeners();
  }

  /// Called when a guided routine finishes. Records the streak plus a rich
  /// history entry (calories, intensity, completion) that powers progress.
  Future<void> completeSession(
    DateTime now, {
    required String routineId,
    required String title,
    required int durationSec,
    required int calories,
    required String intensity,
    required double completion,
  }) async {
    // Calendar arithmetic, not Duration: subtract(Duration(days: 1)) lands two
    // calendar days back within the hour after a DST spring-forward.
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    await _storage.recordSession(_dayKey(now), _dayKey(yesterday));
    await _storage.addSession(
      SessionRecord(
        routineId: routineId,
        title: title,
        date: now,
        durationSec: durationSec,
        calories: calories,
        intensity: intensity,
        completion: completion,
      ),
    );
    notifyListeners();
  }

  // ---- Goals & progress ----
  Goal? get goal => _storage.loadGoal();
  List<SessionRecord> get history => _storage.loadHistory();

  Future<void> setGoal(Goal g) async {
    await _storage.saveGoal(g);
    notifyListeners();
  }

  Future<void> clearGoal() async {
    await _storage.clearGoal();
    notifyListeners();
  }

  /// Progress toward the active goal, measured from its start date.
  double goalProgressValue(DateTime now) {
    final g = goal;
    if (g == null) return 0;
    final since = history.where((s) => s.date.isAfter(g.startDate));
    return switch (g.metric) {
      GoalMetric.sessions => since.length.toDouble(),
      GoalMetric.calories => since.fold(0.0, (sum, s) => sum + s.calories),
      GoalMetric.minutes => since.fold(
        0.0,
        (sum, s) => sum + s.durationSec / 60.0,
      ),
    };
  }

  // ---- Weekly plan ----
  WeeklyPlan? get weeklyPlan => _storage.loadWeeklyPlan();

  PlannedDay? todaysPlan(DateTime now) => weeklyPlan?.forWeekday(now.weekday);

  Future<void> saveWeeklyPlan(WeeklyPlan plan) async {
    await _storage.saveWeeklyPlan(plan);
    notifyListeners();
    _enqueueReminderOp(() => _applyWeeklyPlan(plan));
  }

  Future<void> _applyWeeklyPlan(WeeklyPlan plan) async {
    try {
      await _notifications.requestPermissions();
      await _notifications.cancelWeeklyPlan();
      for (final d in plan.days) {
        await _notifications.scheduleWeeklyPlanDay(
          weekday: d.weekday,
          hour: d.hour,
          minute: d.minute,
          title: '💪 ${d.part.label} time',
          body:
              'Your ${d.minutes}-min ${d.part.label.toLowerCase()} session is ready. '
              'Even 1 rep counts — let’s go!',
        );
      }
    } catch (_) {}
  }

  Future<void> clearWeeklyPlan() async {
    await _storage.clearWeeklyPlan();
    notifyListeners();
    _enqueueReminderOp(() => _notifications.cancelWeeklyPlan());
  }

  // ---- Care reminders (hydration / screen breaks / medicines) ----
  HydrationConfig get hydration => _storage.loadHydration();
  ScreenBreakConfig get screenBreak => _storage.loadScreenBreak();
  List<Medicine> get medicines => _storage.loadMedicines();

  static const _waterBodies = [
    'A few sips now — your body will thank you 🙂',
    'Water break! Small sips, big difference 💧',
    'Time to hydrate — grab your bottle 💧',
  ];

  /// Persist + reflect instantly; (re)scheduling the notification slots runs
  /// in the background so switches and chips never feel stuck.
  Future<void> setHydration(HydrationConfig c) async {
    await _storage.saveHydration(c);
    notifyListeners();
    _enqueueReminderOp(() => _applyHydration(c));
  }

  Future<void> _applyHydration(HydrationConfig c) async {
    try {
      await _notifications.cancelIds(HydrationConfig.idRange);
      await _notifications.cancel('water'); // legacy single water reminder
      if (!c.enabled) return;
      await _notifications.requestPermissions();
      final times = c.times();
      for (var i = 0; i < times.length; i++) {
        await _notifications.scheduleDailyAt(
          id: HydrationConfig.baseId + i,
          hour: times[i].hour,
          minute: times[i].minute,
          title: '💧 Water break',
          body: _waterBodies[i % _waterBodies.length],
        );
      }
    } catch (_) {}
  }

  Future<void> setScreenBreak(ScreenBreakConfig c) async {
    await _storage.saveScreenBreak(c);
    notifyListeners();
    _enqueueReminderOp(() => _applyScreenBreak(c));
  }

  Future<void> _applyScreenBreak(ScreenBreakConfig c) async {
    try {
      await _notifications.cancelIds(ScreenBreakConfig.idRange);
      if (!c.enabled) return;
      await _notifications.requestPermissions();
      final times = c.times();
      for (var i = 0; i < times.length; i++) {
        await _notifications.scheduleDailyAt(
          id: ScreenBreakConfig.baseId + i,
          hour: times[i].hour,
          minute: times[i].minute,
          title: '👀 Off-screen break',
          body:
              'Stand up, roll the shoulders, and look far away for '
              '20 seconds. Your eyes and back will thank you.',
        );
      }
    } catch (_) {}
  }

  PostureConfig get posture => _storage.loadPosture();

  Future<void> setPosture(PostureConfig c) async {
    await _storage.savePosture(c);
    notifyListeners();
    _enqueueReminderOp(() => _applyPosture(c));
  }

  Future<void> _applyPosture(PostureConfig c) async {
    try {
      await _notifications.cancelIds(PostureConfig.idRange);
      if (!c.enabled) return;
      await _notifications.requestPermissions();
      final times = c.times();
      for (var i = 0; i < times.length; i++) {
        await _notifications.scheduleDailyAt(
          id: PostureConfig.baseId + i,
          hour: times[i].hour,
          minute: times[i].minute,
          title: '🪑 Posture check',
          body:
              'Sit tall — shoulders back and down, chin level, feet flat. '
              'Ten seconds of tall sitting resets everything.',
        );
      }
    } catch (_) {}
  }

  Future<void> saveMedicines(List<Medicine> list) async {
    final bounded = list.take(Medicine.maxMedicines).toList();
    await _storage.saveMedicines(bounded);
    notifyListeners();
    _enqueueReminderOp(() => _applyMedicines(bounded));
  }

  /// Re-registers all medicine notifications. Called when the app resumes on
  /// the medicine screen — the user may have just granted "Alarms &
  /// reminders" in system settings, and doses scheduled before the grant are
  /// stuck on inexact timing until rescheduled.
  void reapplyMedicines() {
    final bounded = medicines.take(Medicine.maxMedicines).toList();
    _enqueueReminderOp(() => _applyMedicines(bounded));
  }

  /// Fires a test notification now and rings a real voice alarm in a few
  /// seconds, so users can confirm sound, permissions and scheduling without
  /// waiting for a dose. Returns false when the OS is blocking notifications.
  Future<bool> sendTestAlarm() async {
    try {
      final granted = await _notifications.requestPermissions();
      await _notifications.showNow(
        id: 499,
        alarm: true,
        title: '⏰ Test alarm',
        body: 'A ringing alarm follows in ~5 seconds. Lock the screen!',
      );
      // Real alarm ring through the voice-alarm engine — uses the first
      // alarm-mode medicine's voice note when one exists.
      final voiced = medicines
          .where((m) => m.alarmMode && m.voicePath != null)
          .toList();
      await VoiceAlarmService.instance.ringTestIn(
        const Duration(seconds: 5),
        voicePath: voiced.isEmpty ? null : voiced.first.voicePath,
      );
      return granted && await _notifications.areEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Health check of the whole notification chain, shown on the medicine
  /// screen so "why is nothing ringing" is answerable on the device itself.
  Future<({bool ready, bool enabled, bool exact, int pending})>
  notificationDiagnostics() async {
    return (
      ready: _notifications.isReady,
      enabled: await _notifications.areEnabled(),
      exact: await _notifications.canScheduleExact(),
      pending: await _notifications.pendingCount(),
    );
  }

  /// Opens the system "Alarms & reminders" grant screen.
  Future<void> requestExactAlarms() =>
      _notifications.requestExactAlarmPermission();

  Future<void> _applyMedicines(List<Medicine> bounded) async {
    try {
      await _notifications.cancelIds(Medicine.idRange);
      // The real ringing for alarm-mode doses: the recorded voice (or the
      // device alarm tone) played by a native foreground service. Runs even
      // for an empty list so deleted medicines stop ringing.
      await VoiceAlarmService.instance.sync(bounded);
      if (bounded.isEmpty) return;
      await _notifications.requestPermissions();
      // Alarm-mode medicines need the "Alarms & reminders" grant to fire at
      // the exact minute (Android 14+ denies it by default).
      if (bounded.any((m) => m.alarmMode)) {
        await _notifications.requestExactAlarmPermission();
      }
      for (var i = 0; i < bounded.length; i++) {
        final med = bounded[i];
        final doses = med.doses.take(Medicine.maxDoses).toList();
        for (var j = 0; j < doses.length; j++) {
          // Alarm-mode doses RING via VoiceAlarmService below — their
          // notification here stays on the gentle channel as a visible
          // backup card rather than a second loud ring.
          await _notifications.scheduleDailyAt(
            id: Medicine.idFor(i, j),
            hour: doses[j].hour,
            minute: doses[j].minute,
            title: med.alarmMode ? '⏰💊 Medicine time!' : '💊 Medicine time',
            body: med.voicePath != null
                ? 'Time to take ${med.name}. Tap to hear your voice note.'
                : 'Time to take ${med.name}.',
            // Tapping the notification plays this medicine's voice note.
            payload: 'med:${med.name}',
          );
        }
      }
    } catch (_) {}
  }

  // ---- Food log (optional calorie counting) ----
  List<FoodEntry> get foodLog => _storage.loadFoodLog();

  List<FoodEntry> foodToday(DateTime now) {
    bool sameDay(DateTime a) =>
        a.year == now.year && a.month == now.month && a.day == now.day;
    return foodLog.where((e) => sameDay(e.date)).toList();
  }

  ({int kcal, int protein}) eatenToday(DateTime now) {
    final today = foodToday(now);
    return (
      kcal: today.fold(0, (sum, e) => sum + e.kcal),
      protein: today.fold(0, (sum, e) => sum + e.proteinG),
    );
  }

  Future<void> addFood(FoodEntry e) async {
    final log = foodLog;
    var entry = e;
    // Ids are creation epoch-ms; two quick adds can collide, and removeFood
    // deletes by id — so a collision would delete both entries at once.
    if (log.any((x) => x.id == entry.id)) {
      final maxId = log.fold(entry.id, (m, x) => x.id > m ? x.id : m);
      entry = FoodEntry(
        id: maxId + 1,
        name: e.name,
        kcal: e.kcal,
        proteinG: e.proteinG,
        date: e.date,
      );
    }
    final list = [entry, ...log].take(1000).toList();
    await _storage.saveFoodLog(list);
    notifyListeners();
  }

  Future<void> removeFood(int id) async {
    final list = foodLog.where((e) => e.id != id).toList();
    await _storage.saveFoodLog(list);
    notifyListeners();
  }

  // ---- Check-ins: weight + mood ----
  List<WeightEntry> get weightLog => _storage.loadWeightLog();
  List<MoodEntry> get moodLog => _storage.loadMoodLog();

  /// Logs a weight entry and updates the profile weight so calorie targets
  /// and burn estimates follow the user's real body.
  Future<void> addWeight(double kg, DateTime now) async {
    final list = [
      WeightEntry(date: now, kg: kg),
      ...weightLog,
    ].take(200).toList();
    await _storage.saveWeightLog(list);
    if (_profile != null) {
      await saveProfile(_profile!.copyWith(weightKg: kg));
    } else {
      notifyListeners();
    }
  }

  MoodEntry? todayMood(DateTime now) {
    for (final m in moodLog) {
      if (isSameDay(m.date, now)) return m;
    }
    return null;
  }

  Future<void> setMood(int level, DateTime now) async {
    final list = [
      MoodEntry(date: now, level: level),
      ...moodLog.where((m) => !isSameDay(m.date, now)),
    ].take(400).toList();
    await _storage.saveMoodLog(list);
    notifyListeners();
  }

  /// Calories burned in workouts completed today.
  int workoutCaloriesToday(DateTime now) {
    bool sameDay(DateTime a) =>
        a.year == now.year && a.month == now.month && a.day == now.day;
    return history
        .where((s) => sameDay(s.date))
        .fold(0, (sum, s) => sum + s.calories);
  }

  /// Totals since a given date (for weekly/monthly summaries).
  ({int sessions, int calories, int minutes}) totalsSince(DateTime from) {
    final since = history.where((s) => s.date.isAfter(from));
    return (
      sessions: since.length,
      calories: since.fold(0, (sum, s) => sum + s.calories),
      minutes: since.fold(0, (sum, s) => sum + (s.durationSec / 60).round()),
    );
  }

  // ---- Backup & restore ----
  String exportData() => _storage.exportJson();

  /// Restores a backup, reloads the profile and re-schedules every reminder
  /// (the restored config is useless if nothing is actually queued with the OS).
  Future<bool> importData(String raw) async {
    final ok = await _storage.importJson(raw);
    if (!ok) return false;
    _profile = _storage.loadProfile();
    notifyListeners();
    _enqueueReminderOp(_reapplyAllReminders);
    return true;
  }

  Future<void> clearAllData() async {
    await _storage.clearAll();
    _profile = null;
    notifyListeners();
    _enqueueReminderOp(_cancelAllReminders);
  }

  Future<void> _reapplyAllReminders() async {
    try {
      await _applyHydration(hydration);
      await _applyScreenBreak(screenBreak);
      await _applyPosture(posture);
      await _applyMedicines(medicines);
      final plan = weeklyPlan;
      if (plan != null) await _applyWeeklyPlan(plan);
      // The daily basics too — their restored toggles say "on", but nothing
      // is registered with the OS on this device until we reschedule.
      for (final r in kBasicReminders) {
        if (!reminderEnabled(r.key)) continue;
        await _notifications.scheduleDaily(
          key: r.key,
          hour: reminderHour(r.key, r.defaultHour),
          minute: reminderMinute(r.key, r.defaultMinute),
          title: '${r.emoji} ${r.title}',
          body: r.body,
        );
      }
    } catch (_) {}
  }

  Future<void> _cancelAllReminders() async {
    try {
      await _notifications.cancelIds(HydrationConfig.idRange);
      await _notifications.cancelIds(ScreenBreakConfig.idRange);
      await _notifications.cancelIds(PostureConfig.idRange);
      await _notifications.cancelIds(Medicine.idRange);
      await _notifications.cancelWeeklyPlan();
      for (final key in NotificationService.ids.keys) {
        await _notifications.cancel(key);
      }
    } catch (_) {}
  }

  // ---- Notification permission ----
  /// Null until first checked. False means the OS is blocking every reminder,
  /// so the Rhythm screen shows a "turn these on" banner.
  bool? _notificationsEnabled;
  bool? get notificationsEnabled => _notificationsEnabled;

  Future<void> refreshNotificationPermission() async {
    final enabled = await _notifications.areEnabled();
    if (enabled != _notificationsEnabled) {
      _notificationsEnabled = enabled;
      notifyListeners();
    }
  }

  /// Prompts for permission; returns false if the user must go to Settings.
  Future<bool> enableNotifications() async {
    final granted = await _notifications.requestPermissions();
    _notificationsEnabled = granted;
    notifyListeners();
    return granted;
  }

  // ---- Games (Chirp buddy) ----
  /// Stars Chirp has collected — a gentle, non-punishing reward for playing.
  int get chirpStars => _storage.chirpStars;

  Future<void> addStars(int n) async {
    if (n <= 0) return;
    await _storage.setChirpStars(chirpStars + n);
    notifyListeners();
  }

  /// Per-game personal best (e.g. best guess streak). Only grows.
  int gameBest(String key) => _storage.gameBest(key);

  Future<void> recordGameBest(String key, int value) async {
    if (value > _storage.gameBest(key)) {
      await _storage.setGameBest(key, value);
      notifyListeners();
    }
  }

  // ---- Reminders ----
  bool reminderEnabled(String key) => _storage.reminderEnabled(key);
  int reminderHour(String key, int fallback) =>
      _storage.reminderHour(key, fallback);
  int reminderMinute(String key, int fallback) =>
      _storage.reminderMinute(key, fallback);

  Future<void> toggleReminder({
    required String key,
    required bool enabled,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    // Persist and reflect the switch immediately, so the UI never feels stuck
    // while the (slower) permission prompt + scheduling happen.
    await _storage.setReminderEnabled(key, enabled);
    await _storage.setReminderTime(key, hour, minute);
    notifyListeners();

    try {
      if (enabled) {
        await _notifications.requestPermissions();
        await _notifications.scheduleDaily(
          key: key,
          hour: hour,
          minute: minute,
          title: title,
          body: body,
        );
      } else {
        await _notifications.cancel(key);
      }
    } catch (_) {
      // Scheduling failure shouldn't flip the toggle back on the user.
    }
  }

  Future<void> updateReminderTime({
    required String key,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _storage.setReminderTime(key, hour, minute);
    if (reminderEnabled(key)) {
      await _notifications.requestPermissions();
      await _notifications.scheduleDaily(
        key: key,
        hour: hour,
        minute: minute,
        title: title,
        body: body,
      );
    }
    notifyListeners();
  }
}
