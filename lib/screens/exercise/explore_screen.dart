import 'package:flutter/material.dart';
import '../../data/exercise_library.dart';
import '../../theme/app_theme.dart';
import 'workout_player_screen.dart';

/// Train what YOU want: pick a body part, pick an exercise, start from as
/// little as 1 rep. Everything here is equipment-free.
class ExploreScreen extends StatefulWidget {
  final BodyPart initial;
  const ExploreScreen({super.key, this.initial = BodyPart.fullBody});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late BodyPart _part = widget.initial;

  @override
  Widget build(BuildContext context) {
    final exercises = ExerciseLibrary.byPart(_part);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Train a body part')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Text(
              'No equipment needed. Start from just 1 rep — done beats perfect.',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
            ),
          ),
          Gap.s,
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: BodyPart.values.map((p) {
                final selected = _part == p;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    avatar: Icon(
                      p.icon,
                      size: 17,
                      color: selected ? Colors.white : AppTheme.exercise,
                    ),
                    label: Text(p.label),
                    selected: selected,
                    selectedColor: AppTheme.exercise,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _part = p),
                  ),
                );
              }).toList(),
            ),
          ),
          Gap.s,
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: exercises.length,
              itemBuilder: (_, i) => _exerciseTile(context, exercises[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _exerciseTile(BuildContext context, LibraryExercise e) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openStartSheet(context, e),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.exercise.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(e.part.icon, color: AppTheme.exercise, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      e.focus,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.play_circle_fill_rounded,
                color: AppTheme.exercise,
                size: 30,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openStartSheet(BuildContext context, LibraryExercise e) {
    var reps = 5;
    var seconds = 20;
    var sets = 1;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Widget chips<T>(
            List<T> options,
            T value,
            void Function(T) onPick,
            String Function(T) label,
          ) {
            return Wrap(
              spacing: 8,
              children: options
                  .map(
                    (o) => ChoiceChip(
                      label: Text(label(o)),
                      selected: value == o,
                      onSelected: (_) => setSheet(() => onPick(o)),
                    ),
                  )
                  .toList(),
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Gap.xs,
                Text(
                  e.instruction,
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                Gap.m,
                Text(
                  e.timed ? 'Hold for' : 'Reps — start where you are',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Gap.s,
                if (e.timed)
                  chips<int>(
                    [10, 15, 20, 30, 45, 60],
                    seconds,
                    (v) => seconds = v,
                    (v) => '${v}s',
                  )
                else
                  chips<int>(
                    [1, 3, 5, 8, 10, 15, 20],
                    reps,
                    (v) => reps = v,
                    (v) => '$v',
                  ),
                Gap.m,
                const Text(
                  'Sets',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                Gap.s,
                chips<int>([1, 2, 3], sets, (v) => sets = v, (v) => '$v'),
                Gap.l,
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.exercise,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    e.timed
                        ? 'Start — $sets × ${seconds}s'
                        : 'Start — $sets × $reps reps',
                  ),
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WorkoutPlayerScreen(
                          routine: ExerciseLibrary.quickRoutine(
                            e,
                            reps: reps,
                            sets: sets,
                            seconds: seconds,
                          ),
                          accent: AppTheme.exercise,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
