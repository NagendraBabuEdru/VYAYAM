import 'dart:async';
import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/foundation.dart';
import '../models/care_reminders.dart';

/// Rings medicine doses like a real alarm clock — full volume on the alarm
/// stream, the user's recorded voice as the ringtone (device default alarm
/// sound when no voice note), vibration, full-screen wake, and a Stop button.
/// Backed by the `alarm` package's native foreground service, so it rings
/// even when the app is killed.
///
/// The package's alarms are one-shot, so each ring re-arms itself for the
/// next day (and [sync] re-arms everything on app start).
class VoiceAlarmService {
  VoiceAlarmService._();
  static final VoiceAlarmService instance = VoiceAlarmService._();

  /// Alarm-id space, disjoint from every notification id range.
  static const int baseId = 600;
  static int _idFor(int medIndex, int doseIndex) =>
      baseId + medIndex * Medicine.maxDoses + doseIndex;

  bool _ready = false;
  StreamSubscription<AlarmSet>? _ringSub;

  Future<void> init() async {
    try {
      await Alarm.init();
      // When an alarm rings, immediately arm tomorrow's occurrence so daily
      // doses keep ringing (works whenever the app process is alive; a fresh
      // app start re-arms everything via sync()).
      _ringSub = Alarm.ringing.listen((set) {
        for (final a in set.alarms) {
          if (a.id < baseId ||
              a.id >= baseId + Medicine.maxMedicines * Medicine.maxDoses) {
            continue;
          }
          Alarm.set(
            alarmSettings: a.copyWith(
              dateTime: a.dateTime.add(const Duration(days: 1)),
            ),
          );
        }
      });
      _ready = true;
    } catch (e) {
      debugPrint('VoiceAlarmService init failed: $e');
      _ready = false;
    }
  }

  /// Cancels all medicine voice alarms and re-arms one per alarm-mode dose at
  /// its next occurrence. Call after any medicine change and on app start.
  Future<void> sync(List<Medicine> meds) async {
    if (!_ready) return;
    try {
      final existing = await Alarm.getAlarms();
      for (final a in existing) {
        if (a.id >= baseId &&
            a.id < baseId + Medicine.maxMedicines * Medicine.maxDoses) {
          await Alarm.stop(a.id);
        }
      }
      final bounded = meds.take(Medicine.maxMedicines).toList();
      for (var i = 0; i < bounded.length; i++) {
        final med = bounded[i];
        if (!med.alarmMode) continue;
        final doses = med.doses.take(Medicine.maxDoses).toList();
        for (var j = 0; j < doses.length; j++) {
          await Alarm.set(
            alarmSettings: AlarmSettings(
              id: _idFor(i, j),
              dateTime: _nextOccurrence(doses[j]),
              // The recorded voice rings as the alarm; null falls back to
              // the device's default alarm sound.
              assetAudioPath: med.voicePath,
              loopAudio: true,
              vibrate: true,
              androidFullScreenIntent: true,
              warningNotificationOnKill: false,
              volumeSettings: const VolumeSettings.fixed(
                volume: 0.9,
                volumeEnforced: true,
              ),
              notificationSettings: NotificationSettings(
                title: '⏰💊 Medicine time!',
                body: 'Time to take ${med.name}.',
                stopButton: 'Taken ✓',
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('VoiceAlarmService sync failed: $e');
    }
  }

  /// Rings a short test alarm [delay] from now (loops off so it stops alone).
  Future<void> ringTestIn(Duration delay, {String? voicePath}) async {
    if (!_ready) return;
    try {
      await Alarm.set(
        alarmSettings: AlarmSettings(
          id: 599,
          dateTime: DateTime.now().add(delay),
          assetAudioPath: voicePath,
          loopAudio: false,
          vibrate: true,
          androidFullScreenIntent: true,
          warningNotificationOnKill: false,
          volumeSettings: const VolumeSettings.fixed(
            volume: 0.9,
            volumeEnforced: true,
          ),
          notificationSettings: const NotificationSettings(
            title: '⏰ Test alarm',
            body: 'This is how medicine alarms will ring.',
            stopButton: 'Stop',
          ),
        ),
      );
    } catch (e) {
      debugPrint('VoiceAlarmService test failed: $e');
    }
  }

  DateTime _nextOccurrence(DoseTime d) {
    final now = DateTime.now();
    var at = DateTime(now.year, now.month, now.day, d.hour, d.minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    return at;
  }

  void dispose() {
    _ringSub?.cancel();
  }
}
