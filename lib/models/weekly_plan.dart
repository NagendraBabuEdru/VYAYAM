import 'dart:convert';
import '../data/exercise_library.dart';

/// One planned workout day: which weekday, at what free time, for how long,
/// training which body part.
class PlannedDay {
  final int weekday; // DateTime.weekday: 1 = Mon .. 7 = Sun
  final int hour;
  final int minute;
  final int minutes; // session length
  final BodyPart part;

  const PlannedDay({
    required this.weekday,
    required this.hour,
    required this.minute,
    required this.minutes,
    required this.part,
  });

  Map<String, dynamic> toMap() => {
    'weekday': weekday,
    'hour': hour,
    'minute': minute,
    'minutes': minutes,
    'part': part.name,
  };

  factory PlannedDay.fromMap(Map<String, dynamic> m) => PlannedDay(
    weekday: m['weekday'] as int,
    hour: m['hour'] as int,
    minute: m['minute'] as int,
    minutes: m['minutes'] as int,
    part: BodyPart.values.byName(m['part'] as String),
  );

  static const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  String get dayLabel => dayNames[weekday - 1];
}

/// A week of planned sessions, generated from the user's free days/time.
class WeeklyPlan {
  final List<PlannedDay> days;
  final DateTime createdAt;

  const WeeklyPlan({required this.days, required this.createdAt});

  /// Rotates body parts across the chosen days so the week covers the whole
  /// body and never hits the same muscles two sessions in a row.
  static WeeklyPlan generate({
    required List<int> weekdays,
    required int hour,
    required int minute,
    required int minutes,
    required DateTime now,
  }) {
    const rotation = [
      BodyPart.fullBody,
      BodyPart.legs,
      BodyPart.core,
      BodyPart.chest,
      BodyPart.backShoulders,
      BodyPart.arms,
      BodyPart.fullBody,
    ];
    final sorted = [...weekdays]..sort();
    return WeeklyPlan(
      days: [
        for (var i = 0; i < sorted.length; i++)
          PlannedDay(
            weekday: sorted[i],
            hour: hour,
            minute: minute,
            minutes: minutes,
            part: rotation[i % rotation.length],
          ),
      ],
      createdAt: now,
    );
  }

  PlannedDay? forWeekday(int weekday) {
    for (final d in days) {
      if (d.weekday == weekday) return d;
    }
    return null;
  }

  String toJson() => jsonEncode({
    'createdAt': createdAt.toIso8601String(),
    'days': days.map((d) => d.toMap()).toList(),
  });

  factory WeeklyPlan.fromJson(String s) {
    final m = jsonDecode(s) as Map<String, dynamic>;
    return WeeklyPlan(
      createdAt: DateTime.parse(m['createdAt'] as String),
      days: (m['days'] as List<dynamic>)
          .map((e) => PlannedDay.fromMap(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
