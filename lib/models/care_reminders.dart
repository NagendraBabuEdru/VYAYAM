import 'dart:convert';

/// A time of day for a reminder dose/slot.
class DoseTime {
  final int hour;
  final int minute;
  const DoseTime(this.hour, this.minute);

  Map<String, dynamic> toMap() => {'h': hour, 'm': minute};
  factory DoseTime.fromMap(Map<String, dynamic> m) =>
      DoseTime(m['h'] as int, m['m'] as int);
}

/// Frequent water reminders: every [intervalHours] within a daily window.
class HydrationConfig {
  final bool enabled;
  final int intervalHours; // 1..3
  final int startHour;
  final int endHour;

  const HydrationConfig({
    this.enabled = false,
    this.intervalHours = 2,
    this.startHour = 9,
    this.endHour = 21,
  });

  /// Notification ids reserved for hydration slots.
  static const int baseId = 300;
  static const int maxSlots = 14;
  static Iterable<int> get idRange =>
      List.generate(maxSlots, (i) => baseId + i);

  /// The daily reminder times this config produces.
  List<DoseTime> times() {
    final list = <DoseTime>[];
    for (
      var h = startHour;
      h <= endHour && list.length < maxSlots;
      h += intervalHours
    ) {
      list.add(DoseTime(h, 0));
    }
    return list;
  }

  HydrationConfig copyWith({
    bool? enabled,
    int? intervalHours,
    int? startHour,
    int? endHour,
  }) => HydrationConfig(
    enabled: enabled ?? this.enabled,
    intervalHours: intervalHours ?? this.intervalHours,
    startHour: startHour ?? this.startHour,
    endHour: endHour ?? this.endHour,
  );

  String toJson() => jsonEncode({
    'enabled': enabled,
    'intervalHours': intervalHours,
    'startHour': startHour,
    'endHour': endHour,
  });

  factory HydrationConfig.fromJson(String s) {
    final m = jsonDecode(s) as Map<String, dynamic>;
    return HydrationConfig(
      enabled: m['enabled'] as bool? ?? false,
      intervalHours: m['intervalHours'] as int? ?? 2,
      startHour: m['startHour'] as int? ?? 9,
      endHour: m['endHour'] as int? ?? 21,
    );
  }
}

/// Off-screen breaks for desk workers: every [intervalMinutes] within
/// working hours. Stand up, stretch, rest the eyes (20-20-20).
class ScreenBreakConfig {
  final bool enabled;
  final int intervalMinutes; // 30/45/60/90
  final int startHour;
  final int endHour;

  const ScreenBreakConfig({
    this.enabled = false,
    this.intervalMinutes = 60,
    this.startHour = 9,
    this.endHour = 18,
  });

  static const int baseId = 340;
  static const int maxSlots = 24;
  static Iterable<int> get idRange =>
      List.generate(maxSlots, (i) => baseId + i);

  List<DoseTime> times() {
    final list = <DoseTime>[];
    var mins = startHour * 60;
    final end = endHour * 60;
    while (mins <= end && list.length < maxSlots) {
      list.add(DoseTime(mins ~/ 60, mins % 60));
      mins += intervalMinutes;
    }
    return list;
  }

  ScreenBreakConfig copyWith({
    bool? enabled,
    int? intervalMinutes,
    int? startHour,
    int? endHour,
  }) => ScreenBreakConfig(
    enabled: enabled ?? this.enabled,
    intervalMinutes: intervalMinutes ?? this.intervalMinutes,
    startHour: startHour ?? this.startHour,
    endHour: endHour ?? this.endHour,
  );

  String toJson() => jsonEncode({
    'enabled': enabled,
    'intervalMinutes': intervalMinutes,
    'startHour': startHour,
    'endHour': endHour,
  });

  factory ScreenBreakConfig.fromJson(String s) {
    final m = jsonDecode(s) as Map<String, dynamic>;
    return ScreenBreakConfig(
      enabled: m['enabled'] as bool? ?? false,
      intervalMinutes: m['intervalMinutes'] as int? ?? 60,
      startHour: m['startHour'] as int? ?? 9,
      endHour: m['endHour'] as int? ?? 18,
    );
  }
}

/// Posture check-ins: a gentle "sit tall" nudge every few hours while
/// sitting/working. Pairs with screen breaks for desk workers.
class PostureConfig {
  final bool enabled;
  final int intervalHours; // 1..4
  final int startHour;
  final int endHour;

  const PostureConfig({
    this.enabled = false,
    this.intervalHours = 2,
    this.startHour = 9,
    this.endHour = 18,
  });

  static const int baseId = 370;
  static const int maxSlots = 12;
  static Iterable<int> get idRange =>
      List.generate(maxSlots, (i) => baseId + i);

  List<DoseTime> times() {
    final list = <DoseTime>[];
    for (
      var h = startHour;
      h <= endHour && list.length < maxSlots;
      h += intervalHours
    ) {
      list.add(DoseTime(h, 30)); // offset :30 so it doesn't clash with water
    }
    return list;
  }

  PostureConfig copyWith({
    bool? enabled,
    int? intervalHours,
    int? startHour,
    int? endHour,
  }) => PostureConfig(
    enabled: enabled ?? this.enabled,
    intervalHours: intervalHours ?? this.intervalHours,
    startHour: startHour ?? this.startHour,
    endHour: endHour ?? this.endHour,
  );

  String toJson() => jsonEncode({
    'enabled': enabled,
    'intervalHours': intervalHours,
    'startHour': startHour,
    'endHour': endHour,
  });

  factory PostureConfig.fromJson(String s) {
    final m = jsonDecode(s) as Map<String, dynamic>;
    return PostureConfig(
      enabled: m['enabled'] as bool? ?? false,
      intervalHours: m['intervalHours'] as int? ?? 2,
      startHour: m['startHour'] as int? ?? 9,
      endHour: m['endHour'] as int? ?? 18,
    );
  }
}

/// A medicine with up to [maxDoses] daily dose times — for elders and anyone
/// on regular medication.
class Medicine {
  final String name;
  final List<DoseTime> doses;

  /// Ring like an alarm clock: exact time, alarm sound, wakes the screen.
  /// Off by default — the regular gentle notification.
  final bool alarmMode;

  /// Path to a personal voice note (recorded or picked from storage) that
  /// plays when the reminder is opened. Null = no voice note.
  final String? voicePath;

  const Medicine({
    required this.name,
    required this.doses,
    this.alarmMode = false,
    this.voicePath,
  });

  static const int baseId = 400;
  static const int maxMedicines = 12;
  static const int maxDoses = 3;
  static Iterable<int> get idRange =>
      List.generate(maxMedicines * maxDoses, (i) => baseId + i);

  /// Stable notification id for medicine [medIndex], dose [doseIndex].
  static int idFor(int medIndex, int doseIndex) =>
      baseId + medIndex * maxDoses + doseIndex;

  Map<String, dynamic> toMap() => {
    'name': name,
    'doses': doses.map((d) => d.toMap()).toList(),
    'alarmMode': alarmMode,
    if (voicePath != null) 'voicePath': voicePath,
  };

  factory Medicine.fromMap(Map<String, dynamic> m) => Medicine(
    name: m['name'] as String,
    // Cap at maxDoses so stored data (e.g. from an imported backup) never
    // shows doses that can't get a notification id.
    doses: (m['doses'] as List<dynamic>)
        .take(maxDoses)
        .map((d) => DoseTime.fromMap(d as Map<String, dynamic>))
        .toList(),
    alarmMode: m['alarmMode'] as bool? ?? false,
    voicePath: m['voicePath'] as String?,
  );

  static String encodeList(List<Medicine> list) =>
      jsonEncode(list.map((e) => e.toMap()).toList());

  static List<Medicine> decodeList(String s) => (jsonDecode(s) as List<dynamic>)
      .map((e) => Medicine.fromMap(e as Map<String, dynamic>))
      .toList();
}
