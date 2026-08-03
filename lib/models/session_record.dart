import 'dart:convert';

/// A completed workout, stored in history to power progress & goals.
class SessionRecord {
  final String routineId;
  final String title;
  final DateTime date;
  final int durationSec;
  final int calories;
  final String intensity; // 'easy' | 'just right' | 'tough'
  final double completion; // 0..1 fraction of steps finished (not skipped)

  const SessionRecord({
    required this.routineId,
    required this.title,
    required this.date,
    required this.durationSec,
    required this.calories,
    required this.intensity,
    required this.completion,
  });

  Map<String, dynamic> toMap() => {
    'routineId': routineId,
    'title': title,
    'date': date.toIso8601String(),
    'durationSec': durationSec,
    'calories': calories,
    'intensity': intensity,
    'completion': completion,
  };

  factory SessionRecord.fromMap(Map<String, dynamic> m) => SessionRecord(
    routineId: m['routineId'] as String? ?? '',
    title: m['title'] as String? ?? 'Workout',
    date: DateTime.parse(m['date'] as String),
    durationSec: m['durationSec'] as int? ?? 0,
    calories: m['calories'] as int? ?? 0,
    intensity: m['intensity'] as String? ?? 'just right',
    completion: (m['completion'] as num?)?.toDouble() ?? 1.0,
  );

  static String encodeList(List<SessionRecord> list) =>
      jsonEncode(list.map((e) => e.toMap()).toList());

  static List<SessionRecord> decodeList(String s) {
    final raw = jsonDecode(s) as List<dynamic>;
    return raw
        .map((e) => SessionRecord.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
