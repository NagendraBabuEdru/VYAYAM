import 'package:flutter/material.dart';

/// Equipment / home weights the user has. Drives which routines are available
/// and how many calories a weighted move burns.
enum Equipment { bodyweight, dumbbells, kettlebell, resistanceBand, yogaMat }

extension EquipmentInfo on Equipment {
  String get label => switch (this) {
    Equipment.bodyweight => 'Bodyweight only',
    Equipment.dumbbells => 'Dumbbells',
    Equipment.kettlebell => 'Kettlebell',
    Equipment.resistanceBand => 'Resistance band',
    Equipment.yogaMat => 'Yoga mat',
  };

  IconData get icon => switch (this) {
    Equipment.bodyweight => Icons.accessibility_new_rounded,
    Equipment.dumbbells => Icons.fitness_center_rounded,
    Equipment.kettlebell => Icons.sports_gymnastics_rounded,
    Equipment.resistanceBand => Icons.waves_rounded,
    Equipment.yogaMat => Icons.crop_landscape_rounded,
  };

  /// Whether this piece adds external load (raises calorie burn).
  bool get isWeight =>
      this == Equipment.dumbbells || this == Equipment.kettlebell;
}
