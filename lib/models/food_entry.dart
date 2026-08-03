import 'dart:convert';

/// One logged food item. Logging is optional — users who skip it still get
/// their daily budget; users who log get a live "remaining calories" count.
class FoodEntry {
  final int id; // creation epoch ms — used for delete
  final String name;
  final int kcal;
  final int proteinG;
  final DateTime date;

  const FoodEntry({
    required this.id,
    required this.name,
    required this.kcal,
    required this.proteinG,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'kcal': kcal,
    'proteinG': proteinG,
    'date': date.toIso8601String(),
  };

  factory FoodEntry.fromMap(Map<String, dynamic> m) => FoodEntry(
    id: m['id'] as int,
    name: m['name'] as String? ?? 'Food',
    kcal: m['kcal'] as int? ?? 0,
    proteinG: m['proteinG'] as int? ?? 0,
    date: DateTime.parse(m['date'] as String),
  );

  static String encodeList(List<FoodEntry> list) =>
      jsonEncode(list.map((e) => e.toMap()).toList());

  static List<FoodEntry> decodeList(String s) =>
      (jsonDecode(s) as List<dynamic>)
          .map((e) => FoodEntry.fromMap(e as Map<String, dynamic>))
          .toList();
}
