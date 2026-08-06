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

  /// Called with the notification's payload when the user taps it (set before
  /// [init] so taps that launched the app are not missed).
  void Function(String? payload)? onTap;

  /// Whether the plugin initialised successfully on this device.
  bool get isReady => _ready;

  /// How many notifications are currently registered with the OS scheduler.
  /// -1 if the plugin can't report it.
  Future<int> pendingCount() async {
    try {
      return (await _plugin.pendingNotificationRequests()).length;
    } catch (_) {
      return -1;
    }
  }

  static const _channelId = 'vyayam_reminders';
  static const _channelName = 'Vyayam Reminders';
  static const _alarmChannelId = 'vyayam_alarms';
  static const _alarmChannelName = 'Vyayam Alarms';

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
        onDidReceiveNotificationResponse: (resp) => onTap?.call(resp.payload),
      );
      _ready = true;
    } catch (e) {
      debugPrint('NotificationService init failed: $e');
      _ready = false;
    }
  }

  /// The payload of the notification that launched the app (cold start via a
  /// notification tap), or null. Lets the caller route it through [onTap].
  Future<String?> launchPayload() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp ?? false) {
        return details!.notificationResponse?.payload;
      }
      return null;
    } catch (_) {
      return null;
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

  /// Loud, alarm-style details for time-critical reminders (medicines).
  /// Uses the alarm audio stream, a strong vibration pattern, and wakes the
  /// screen — hard to miss even in the pocket or on the nightstand.
  NotificationDetails get _alarmDetails => NotificationDetails(
    android: AndroidNotificationDetails(
      _alarmChannelId,
      _alarmChannelName,
      channelDescription:
          'Alarm-style reminders that must not be missed (medicines)',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      fullScreenIntent: true,
      // No enableLights here: the plugin's Android side calls setLights with
      // the LED color unguarded, and a null color crashes the notification
      // builder at fire time — the alarm silently never appears.
      vibrationPattern: Int64List.fromList([0, 600, 400, 600, 400, 800]),
      autoCancel: false,
    ),
    iOS: const DarwinNotificationDetails(
      interruptionLevel: InterruptionLevel.timeSensitive,
    ),
  );

  /// Whether the OS allows exact alarms (Android 12+ user-revocable).
  Future<bool> canScheduleExact() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return true;
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system "Alarms & reminders" grant when needed (Android 14+
  /// denies SCHEDULE_EXACT_ALARM by default). Returns whether exact alarms
  /// are allowed afterwards.
  Future<bool> requestExactAlarmPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return true;
      if (await android.canScheduleExactNotifications() ?? false) return true;
      await android.requestExactAlarmsPermission();
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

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

  /// Fires a notification immediately — used by the "test the alarm" button
  /// so users can verify sound/permissions without waiting for a dose time.
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    bool alarm = false,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.show(id, title, body, alarm ? _alarmDetails : _details);
    } catch (e) {
      debugPrint('showNow($id) failed: $e');
    }
  }

  /// One-shot notification after [delay] — verifies the *scheduled* path
  /// (exact alarms, Doze) end to end on the user's device.
  Future<void> scheduleTestIn(
    Duration delay, {
    required int id,
    required String title,
    required String body,
    bool alarm = false,
  }) async {
    if (!_ready) return;
    final exact = alarm && await canScheduleExact();
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.now(tz.local).add(delay),
        alarm ? _alarmDetails : _details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('scheduleTestIn($id) failed: $e');
    }
  }

  /// Schedules a daily-repeating notification with an explicit id — used for
  /// multi-slot reminders (hydration, screen breaks, medicine doses).
  ///
  /// With [alarm] the notification rings on the alarm channel and fires at the
  /// exact minute (when the OS allows exact alarms) instead of Android's
  /// battery-friendly "roughly on time" window.
  Future<void> scheduleDailyAt({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    bool alarm = false,
    String? payload,
  }) async {
    if (!_ready) return;
    final exact = alarm && await canScheduleExact();
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        _nextInstanceOf(hour, minute),
        alarm ? _alarmDetails : _details,
        payload: payload,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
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
