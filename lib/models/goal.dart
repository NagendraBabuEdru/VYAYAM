import 'dart:convert';

/// What the user is tracking toward.
enum GoalMetric { sessions, calories, minutes }

extension GoalMetricInfo on GoalMetric {
  String get label => switch (this) {
    GoalMetric.sessions => 'Workouts',
    GoalMetric.calories => 'Calories burned',
    GoalMetric.minutes => 'Active minutes',
  };
  String get unit => switch (this) {
    GoalMetric.sessions => 'workouts',
    GoalMetric.calories => 'kcal',
    GoalMetric.minutes => 'min',
  };
}

/// A time-bound target, e.g. "Do 30 workouts in 1 month" or "Burn 12000 kcal
/// in 3 months". Progress is computed from the session history.
class Goal {
  final GoalMetric metric;
  final int target;
  final int durationDays; // 30 or 90
  final DateTime startDate;

  const Goal({
    required this.metric,
    required this.target,
    required this.durationDays,
    required this.startDate,
  });

  DateTime get endDate => startDate.add(Duration(days: durationDays));

  int daysElapsed(DateTime now) =>
      now.difference(startDate).inDays.clamp(0, durationDays);
  int daysLeft(DateTime now) =>
      (durationDays - daysElapsed(now)).clamp(0, durationDays);

  /// Where the user *should* be by now to stay on pace (0..target).
  double expectedByNow(DateTime now) {
    if (durationDays == 0) return target.toDouble();
    return target * (daysElapsed(now) / durationDays);
  }

  Map<String, dynamic> toMap() => {
    'metric': metric.name,
    'target': target,
    'durationDays': durationDays,
    'startDate': startDate.toIso8601String(),
  };

  factory Goal.fromMap(Map<String, dynamic> m) => Goal(
    metric: GoalMetric.values.byName(m['metric'] as String),
    target: m['target'] as int,
    durationDays: m['durationDays'] as int,
    startDate: DateTime.parse(m['startDate'] as String),
  );

  String toJson() => jsonEncode(toMap());
  factory Goal.fromJson(String s) =>
      Goal.fromMap(jsonDecode(s) as Map<String, dynamic>);
}
