import 'dart:convert';

/// A logged body-weight entry (users log weekly-ish; we chart the trend).
class WeightEntry {
  final DateTime date;
  final double kg;
  const WeightEntry({required this.date, required this.kg});

  Map<String, dynamic> toMap() => {'date': date.toIso8601String(), 'kg': kg};
  factory WeightEntry.fromMap(Map<String, dynamic> m) => WeightEntry(
    date: DateTime.parse(m['date'] as String),
    kg: (m['kg'] as num).toDouble(),
  );

  static String encodeList(List<WeightEntry> l) =>
      jsonEncode(l.map((e) => e.toMap()).toList());
  static List<WeightEntry> decodeList(String s) =>
      (jsonDecode(s) as List<dynamic>)
          .map((e) => WeightEntry.fromMap(e as Map<String, dynamic>))
          .toList();
}

/// One-tap daily energy/mood: 1 = low, 2 = okay, 3 = great.
class MoodEntry {
  final DateTime date;
  final int level;
  const MoodEntry({required this.date, required this.level});

  static const emojis = {1: '😴', 2: '🙂', 3: '⚡'};
  String get emoji => emojis[level] ?? '🙂';

  Map<String, dynamic> toMap() => {
    'date': date.toIso8601String(),
    'level': level,
  };
  factory MoodEntry.fromMap(Map<String, dynamic> m) => MoodEntry(
    date: DateTime.parse(m['date'] as String),
    level: m['level'] as int,
  );

  static String encodeList(List<MoodEntry> l) =>
      jsonEncode(l.map((e) => e.toMap()).toList());
  static List<MoodEntry> decodeList(String s) =>
      (jsonDecode(s) as List<dynamic>)
          .map((e) => MoodEntry.fromMap(e as Map<String, dynamic>))
          .toList();
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
