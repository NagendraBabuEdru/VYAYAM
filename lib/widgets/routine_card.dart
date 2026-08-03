import 'package:flutter/material.dart';
import '../models/routine.dart';
import '../theme/app_theme.dart';
import '../screens/exercise/routine_detail_screen.dart';

/// A tappable card summarising a routine. Shared by the Exercise and Yoga
/// pillars so both feel consistent.
class RoutineCard extends StatelessWidget {
  final Routine routine;
  final Color accent;
  const RoutineCard({super.key, required this.routine, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                RoutineDetailScreen(routine: routine, accent: accent),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(routine.icon, color: accent, size: 28),
              ),
              Gap.m,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Gap.xs,
                    Text(
                      routine.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Gap.s,
                    Row(
                      children: [
                        _tag(
                          context,
                          Icons.timer_outlined,
                          routine.durationLabel,
                        ),
                        const SizedBox(width: 10),
                        _tag(
                          context,
                          Icons.repeat_rounded,
                          '${routine.activeMoves} moves',
                        ),
                        const SizedBox(width: 10),
                        _tag(
                          context,
                          Icons.bar_chart_rounded,
                          routine.difficulty.label,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(BuildContext context, IconData icon, String text) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: c),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 11.5, color: c)),
      ],
    );
  }
}
