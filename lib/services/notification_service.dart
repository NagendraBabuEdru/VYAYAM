import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

/// Schedules the daily "rhythm" reminders — water, snack, sleep, workout.
///
/// Each reminder type gets a fixed notification id so re-scheduling replaces
/// the previous one cleanly.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'vyayam_reminders';
  static const _channelName = 'Vyayam Reminders';

  /// Stable ids per reminder key.
  static const Map<String, int> ids = {
    'water': 101,
    'snack': 102,
    'sleep': 103,
    'workout': 104,
    'sunlight': 105,
    'walk': 106,
  };

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      // tz.local defaults to UTC — without this, every reminder fires at the
      // UTC wall-clock time instead of the device's (hours off for most users).
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (e) {
        debugPrint('Could not resolve device timezone, using UTC: $e');
      }
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      await _plugin.initialize(
        const InitializationSettings(android: android, iOS: ios),
      );
      _ready = true;
    } catch (e) {
      debugPrint('NotificationService init failed: $e');
      _ready = false;
    }
  }

  /// Ask the user for notification permission (Android 13+ / iOS).
  /// Returns whether notifications ended up allowed.
  Future<bool> requestPermissions() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        return granted ?? await areEnabled();
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Whether the OS is currently letting us post notifications. When this is
  /// false every scheduled reminder silently does nothing, so the UI surfaces
  /// it instead of leaving the user wondering.
  Future<bool> areEnabled() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.areNotificationsEnabled() ?? true;
      }
      return true; // iOS/other: assume allowed unless we learn otherwise
    } catch (_) {
      return true; // never block the UI on a platform quirk
    }
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Gentle nudges for water, snacks, sleep & workouts',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Schedule a reminder that repeats every day at [hour]:[minute].
  Future<void> scheduleDaily({
    required String key,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (!_ready) return;
    final id = ids[key];
    if (id == null) return;
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        _nextInstanceOf(hour, minute),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // repeat daily
      );
    } catch (e) {
      debugPrint('scheduleDaily($key) failed: $e');
    }
  }

  Future<void> cancel(String key) async {
    final id = ids[key];
    if (id != null) await _plugin.cancel(id);
  }

  /// Schedules a daily-repeating notification with an explicit id — used for
  /// multi-slot reminders (hydration, screen breaks, medicine doses).
  Future<void> scheduleDailyAt({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        _nextInstanceOf(hour, minute),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('scheduleDailyAt($id) failed: $e');
    }
  }

  Future<void> cancelIds(Iterable<int> ids) async {
    for (final id in ids) {
      try {
        await _plugin.cancel(id);
      } catch (_) {}
    }
  }

  // ---- Weekly plan reminders (one per weekday, ids 201..207) ----
  static int _planId(int weekday) => 200 + weekday;

  /// Schedules a reminder that repeats every week on [weekday] at [hour]:[minute].
  Future<void> scheduleWeeklyPlanDay({
    required int weekday, // 1 = Mon .. 7 = Sun
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.zonedSchedule(
        _planId(weekday),
        title,
        body,
        _nextInstanceOfWeekday(weekday, hour, minute),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    } catch (e) {
      debugPrint('scheduleWeeklyPlanDay($weekday) failed: $e');
    }
  }

  Future<void> cancelWeeklyPlan() async {
    for (var wd = 1; wd <= 7; wd++) {
      try {
        await _plugin.cancel(_planId(wd));
      } catch (_) {}
    }
  }

  tz.TZDateTime _nextInstanceOfWeekday(int weekday, int hour, int minute) {
    var scheduled = _nextInstanceOf(hour, minute);
    while (scheduled.weekday != weekday) {
      scheduled = _nextDaySameTime(scheduled, hour, minute);
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = _nextDaySameTime(scheduled, hour, minute);
    }
    return scheduled;
  }

  /// Advances one calendar day keeping the wall-clock time. `add(Duration)` is
  /// absolute-time arithmetic and shifts the hour across DST transitions.
  tz.TZDateTime _nextDaySameTime(tz.TZDateTime d, int hour, int minute) =>
      tz.TZDateTime(tz.local, d.year, d.month, d.day + 1, hour, minute);
}
