import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/storage_service.dart';

enum StepStatus { unknown, granted, denied, unavailable }

/// Tracks the user's daily step count using the phone's built-in step sensor.
///
/// The sensor reports a cumulative total since the last reboot, so we keep a
/// per-day baseline in storage and expose today's steps as (current - baseline).
class StepTracker extends ChangeNotifier {
  StepTracker(this._storage);

  final StorageService _storage;
  StreamSubscription<StepCount>? _sub;

  StepStatus status = StepStatus.unknown;
  int todaySteps = 0;

  int get goal => _storage.stepGoal;
  double get progress => goal == 0 ? 0 : (todaySteps / goal).clamp(0.0, 1.0);

  Future<void> setDailyGoal(int steps) async {
    await _storage.setStepGoal(steps);
    notifyListeners();
  }

  /// Rough calories for [steps], counting only steps beyond a 2000-step
  /// daily-living baseline (that part is already inside the user's TDEE).
  /// ~0.53 kcal per kg per km at a 0.76 m stride.
  static int stepCalories(double weightKg, int steps) {
    final counted = (steps - 2000).clamp(0, 200000);
    return (counted * 0.00076 * 0.53 * weightKg).round();
  }

  static String _dayKey(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  /// Ask for the activity-recognition permission and start listening.
  Future<void> start() async {
    try {
      final result = await Permission.activityRecognition.request();
      if (!result.isGranted) {
        status = StepStatus.denied;
        notifyListeners();
        return;
      }
      status = StepStatus.granted;
      _sub = Pedometer.stepCountStream.listen(
        _onStep,
        onError: (_) {
          status = StepStatus.unavailable;
          notifyListeners();
        },
        cancelOnError: false,
      );
      notifyListeners();
    } catch (_) {
      status = StepStatus.unavailable;
      notifyListeners();
    }
  }

  void _onStep(StepCount event) {
    final today = _dayKey(DateTime.now());
    final cumulative = event.steps;
    var baseline = _storage.stepBaseline;

    // New day, first-ever reading, or a reboot (sensor reset below baseline):
    // re-anchor the baseline to the current cumulative value.
    if (_storage.stepDay != today || cumulative < baseline) {
      baseline = cumulative;
      _storage.setStepBaseline(today, baseline);
    }

    final steps = cumulative - baseline;
    if (steps != todaySteps) {
      todaySteps = steps < 0 ? 0 : steps;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
