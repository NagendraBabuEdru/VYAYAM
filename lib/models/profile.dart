import 'dart:convert';
import 'equipment.dart';

/// Which age "mode" the app is tuned to. Only [youthAdult] is fully built in
/// v1; the others are placeholders for the all-ages roadmap.
enum AgeGroup { kids, youthAdult, women, senior }

enum Gender { male, female, other }

/// The user's primary fitness goal — drives calorie targets and default focus.
enum FitnessGoal { loseFat, buildMuscle, stayFit }

enum ActivityLevel { sedentary, light, moderate, active }

/// The onboarding profile. Persisted as JSON in [StorageService].
class Profile {
  final String name;
  final AgeGroup ageGroup;
  final Gender gender;
  final FitnessGoal goal;
  final ActivityLevel activity;
  final int age; // years
  final double heightCm;
  final double weightKg;
  final Set<Equipment> equipment;

  const Profile({
    required this.name,
    required this.ageGroup,
    required this.gender,
    required this.goal,
    required this.activity,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    this.equipment = const {Equipment.bodyweight},
  });

  /// Whether the user has external weights (raises calorie burn on weighted moves).
  bool get hasWeights => equipment.any((e) => e.isWeight);

  /// Mifflin-St Jeor Basal Metabolic Rate.
  double get bmr {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    switch (gender) {
      case Gender.male:
        return base + 5;
      case Gender.female:
        return base - 161;
      case Gender.other:
        return base - 78; // average of the two
    }
  }

  /// Total Daily Energy Expenditure, adjusted for the chosen goal.
  ///
  /// Note: these are general-guideline estimates, not medical advice.
  int get dailyCalorieTarget {
    const factors = {
      ActivityLevel.sedentary: 1.2,
      ActivityLevel.light: 1.375,
      ActivityLevel.moderate: 1.55,
      ActivityLevel.active: 1.725,
    };
    final tdee = bmr * (factors[activity] ?? 1.2);
    switch (goal) {
      case FitnessGoal.loseFat:
        return (tdee - 400).round();
      case FitnessGoal.buildMuscle:
        return (tdee + 300).round();
      case FitnessGoal.stayFit:
        return tdee.round();
    }
  }

  /// Suggested daily protein in grams (~1.6 g/kg for active goals).
  int get proteinTargetG {
    final perKg = goal == FitnessGoal.stayFit ? 1.2 : 1.6;
    return (weightKg * perKg).round();
  }

  /// Suggested daily water in millilitres (~35 ml/kg).
  int get waterTargetMl => (weightKg * 35).round();

  Profile copyWith({
    String? name,
    AgeGroup? ageGroup,
    Gender? gender,
    FitnessGoal? goal,
    ActivityLevel? activity,
    int? age,
    double? heightCm,
    double? weightKg,
    Set<Equipment>? equipment,
  }) {
    return Profile(
      name: name ?? this.name,
      ageGroup: ageGroup ?? this.ageGroup,
      gender: gender ?? this.gender,
      goal: goal ?? this.goal,
      activity: activity ?? this.activity,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      equipment: equipment ?? this.equipment,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'ageGroup': ageGroup.name,
    'gender': gender.name,
    'goal': goal.name,
    'activity': activity.name,
    'age': age,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'equipment': equipment.map((e) => e.name).toList(),
  };

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
    name: m['name'] as String? ?? '',
    ageGroup: AgeGroup.values.byName(m['ageGroup'] as String),
    gender: Gender.values.byName(m['gender'] as String),
    goal: FitnessGoal.values.byName(m['goal'] as String),
    activity: ActivityLevel.values.byName(m['activity'] as String),
    age: m['age'] as int,
    heightCm: (m['heightCm'] as num).toDouble(),
    weightKg: (m['weightKg'] as num).toDouble(),
    equipment:
        (m['equipment'] as List<dynamic>?)
            ?.map((e) => Equipment.values.byName(e as String))
            .toSet() ??
        const {Equipment.bodyweight},
  );

  String toJson() => jsonEncode(toMap());
  factory Profile.fromJson(String s) =>
      Profile.fromMap(jsonDecode(s) as Map<String, dynamic>);
}

extension FitnessGoalLabel on FitnessGoal {
  String get label => switch (this) {
    FitnessGoal.loseFat => 'Lose fat',
    FitnessGoal.buildMuscle => 'Build muscle',
    FitnessGoal.stayFit => 'Stay fit',
  };
}

extension ActivityLevelLabel on ActivityLevel {
  String get label => switch (this) {
    ActivityLevel.sedentary => 'Mostly sitting',
    ActivityLevel.light => 'Lightly active',
    ActivityLevel.moderate => 'Moderately active',
    ActivityLevel.active => 'Very active',
  };
}

extension GenderLabel on Gender {
  String get label => switch (this) {
    Gender.male => 'Male',
    Gender.female => 'Female',
    Gender.other => 'Prefer not to say',
  };
}
