import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../exercise/exercise_screen.dart';
import '../yoga/yoga_screen.dart';

/// Exercise and Mind & Yoga share one tab: both are "movement for the body
/// and mind", freeing the bottom bar to lead with the health pillars
/// (medicine reminders, daily rhythm, nutrition).
class MoveMindScreen extends StatefulWidget {
  const MoveMindScreen({super.key});

  @override
  State<MoveMindScreen> createState() => _MoveMindScreenState();
}

class _MoveMindScreenState extends State<MoveMindScreen> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.fitness_center),
                  label: Text('Workouts'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.self_improvement),
                  label: Text('Mind & Yoga'),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (s) => setState(() => _section = s.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor:
                    (_section == 0 ? AppTheme.exercise : AppTheme.yoga)
                        .withValues(alpha: 0.15),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _section,
              children: const [ExerciseScreen(), YogaScreen()],
            ),
          ),
        ],
      ),
    );
  }
}
