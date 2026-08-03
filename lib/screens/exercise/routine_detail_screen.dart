import 'package:flutter/material.dart';
import '../../models/routine.dart';
import '../../theme/app_theme.dart';
import 'workout_player_screen.dart';

/// Shows the full step list of a routine with a big "Start" button that
/// launches the voice-guided player.
class RoutineDetailScreen extends StatelessWidget {
  final Routine routine;
  final Color accent;
  const RoutineDetailScreen({
    super.key,
    required this.routine,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(routine.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(routine.icon, color: accent, size: 40),
                Gap.m,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.subtitle,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Gap.xs,
                      Text(
                        '${routine.durationLabel} • ${routine.activeMoves} moves • ${routine.difficulty.label}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Gap.l,
          Row(
            children: [
              Icon(Icons.record_voice_over_rounded, size: 18, color: accent),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Voice-guided — no need to watch the screen.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          Gap.l,
          const Text(
            'The plan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Gap.s,
          ...routine.steps.asMap().entries.map((e) {
            final i = e.key;
            final step = e.value;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: step.isRest
                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                    : accent.withValues(alpha: 0.15),
                foregroundColor: step.isRest
                    ? Theme.of(context).colorScheme.onSurface
                    : accent,
                child: step.isRest
                    ? const Icon(Icons.bedtime_outlined, size: 18)
                    : Text('${i + 1}'),
              ),
              title: Text(
                step.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(step.focus),
              trailing: Text(
                step.metricLabel,
                style: TextStyle(fontWeight: FontWeight.w700, color: accent),
              ),
            );
          }),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: accent),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start guided session'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    WorkoutPlayerScreen(routine: routine, accent: accent),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
