import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/app_state.dart';
import 'providers/step_tracker.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/media_library.dart';
import 'services/voice_alarm_service.dart';
import 'services/voice_note_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await StorageService.init();
  final notifications = NotificationService();
  // Tapping a medicine reminder plays that medicine's personal voice note.
  notifications.onTap = (payload) {
    if (payload == null || !payload.startsWith('med:')) return;
    final name = payload.substring(4);
    for (final med in storage.loadMedicines()) {
      if (med.name == name && med.voicePath != null) {
        VoiceNoteService.instance.play(med.voicePath!);
        break;
      }
    }
  };
  await notifications.init();
  // Cold start: the app may have been launched by tapping the reminder.
  final launch = await notifications.launchPayload();
  if (launch != null) notifications.onTap?.call(launch);
  // Voice alarms: ring alarm-mode doses with the recorded voice. The engine's
  // alarms are one-shot, so re-arm on every app start and after each ring
  // finishes (never during — re-setting a ringing id silences it).
  await VoiceAlarmService.instance.init();
  VoiceAlarmService.instance.onDoseAlarmFinished = () =>
      VoiceAlarmService.instance.sync(storage.loadMedicines());
  unawaited(VoiceAlarmService.instance.sync(storage.loadMedicines()));
  await MediaLibrary.init(); // scan bundled exercise clips

  final steps = StepTracker(storage);
  // Fire-and-forget: requests the sensor permission and starts counting.
  steps.start();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState(storage, notifications)),
        ChangeNotifierProvider.value(value: steps),
      ],
      child: const VyayamApp(),
    ),
  );
}
