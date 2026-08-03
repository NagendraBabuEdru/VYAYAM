import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/exercise_library.dart';
import '../../data/routine_data.dart';
import '../../models/goal.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/routine_card.dart';
import '../home/home_shell.dart';
import '../progress/progress_screen.dart';
import 'explore_screen.dart';

/// The Exercise pillar: your goal, a body-part explorer, and the workout list.
/// Today's glance, plan and mood live on Home now.
class ExerciseScreen extends StatelessWidget {
  const ExerciseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          const PillarHeader(
            greeting: 'Let’s get moving',
            title: 'Move today',
            accent: AppTheme.exercise,
          ),
          Gap.s,
          _goalCard(context, state),
          Gap.l,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Train a body part',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Gap.s,
          _bodyPartStrip(context),
          Gap.l,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Workouts',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Gap.s,
          ...RoutineData.workouts.map(
            (r) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: RoutineCard(routine: r, accent: AppTheme.exercise),
            ),
          ),
          Gap.s,
          _disclaimer(context),
        ],
      ),
    );
  }

  /// Horizontal strip of body parts → the equipment-free exercise explorer.
  Widget _bodyPartStrip(BuildContext context) {
    // Grow the strip with the user's font size so labels never clip.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    return SizedBox(
      height: 92 * scale,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: BodyPart.values.map((p) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ExploreScreen(initial: p)),
              ),
              child: Container(
                width: 86,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(p.icon, color: AppTheme.exercise, size: 26),
                    const SizedBox(height: 6),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          p.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _goalCard(BuildContext context, AppState state) {
    final goal = state.goal;
    final now = DateTime.now();

    if (goal == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              center: Alignment(-0.8, -1.2),
              radius: 2.0,
              colors: [AppTheme.stageTop, AppTheme.stageBottom],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Set a goal 🎯',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Gap.xs,
              Text(
                'Pick a 1 or 3-month target. I’ll track your workouts, '
                'calories and progress toward it.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
              ),
              Gap.m,
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.exercise,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProgressScreen()),
                ),
                child: const Text('Set my goal'),
              ),
            ],
          ),
        ),
      );
    }

    final value = state.goalProgressValue(now);
    final pct = (value / goal.target).clamp(0.0, 1.0);
    final expected = goal.expectedByNow(now);
    final onPace = value >= expected;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const ProgressScreen())),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              center: Alignment(-0.8, -1.2),
              radius: 2.0,
              colors: [AppTheme.stageTop, AppTheme.stageBottom],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${goal.metric.label} goal',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (onPace ? AppTheme.nutrition : AppTheme.exercise)
                          .withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      onPace ? 'On track' : 'Push a bit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: onPace
                            ? const Color(0xFF4BE3A6)
                            : const Color(0xFFFF9C86),
                      ),
                    ),
                  ),
                ],
              ),
              Gap.s,
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${value.round()}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    ' / ${goal.target} ${goal.metric.unit}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${goal.daysLeft(now)} days left',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              Gap.s,
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 10,
                  color: AppTheme.exercise,
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _disclaimer(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        'Routines are general guidance, not medical advice. Stop if you feel '
        'pain and consult a doctor before starting a new programme.',
        style: TextStyle(
          fontSize: 11.5,
          color: Theme.of(
            context,
          ).colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
        ),
      ),
    );
  }
}
