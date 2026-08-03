import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/app_state.dart';
import 'providers/step_tracker.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/media_library.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await StorageService.init();
  final notifications = NotificationService();
  await notifications.init();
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
