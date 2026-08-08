import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/exercise_library.dart';
import '../../models/care_reminders.dart';
import '../../models/checkins.dart';
import '../../providers/app_state.dart';
import '../../providers/step_tracker.dart';
import '../../theme/app_theme.dart';
import '../exercise/workout_player_screen.dart';
import '../games/games_hub.dart';
import '../planner/planner_screen.dart';
import '../progress/progress_screen.dart';
import '../rhythm/medicine_list_screen.dart';
import '../settings/profile_settings_screen.dart';
import 'home_shell.dart';

/// The landing dashboard, health-first: a warm greeting, today's glance,
/// medicines (tablets) front and centre, today's planned session, a daily
/// energy check-in, and quick jumps into every pillar and the games.
class HomeScreen extends StatelessWidget {
  /// Switches the bottom-nav tab (Rhythm 1, Nutrition 2, Move & Mind 3).
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final name = state.profile?.name ?? 'Friend';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          PillarHeader(
            greeting: 'Hi $name 👋',
            title: 'Today',
            accent: AppTheme.seed,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Progress',
                  icon: const Icon(Icons.insights_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProgressScreen()),
                  ),
                ),
                IconButton(
                  tooltip: 'Profile & settings',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ProfileSettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Gap.s,
          const _GlanceRow(),
          Gap.m,
          const _MedicineCard(),
          Gap.m,
          _TodayPlanCard(),
          _MoodCard(),
          Gap.l,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Jump in',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Gap.s,
          _QuickActions(onNavigate: onNavigate),
        ],
      ),
    );
  }
}

// ---------------- Today at a glance ----------------

class _GlanceRow extends StatelessWidget {
  const _GlanceRow();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tracker = context.watch<StepTracker>();
    final now = DateTime.now();
    final weight = state.profile?.weightKg ?? 65;

    final steps = tracker.todaySteps;
    final stepsShown = tracker.status == StepStatus.granted ? '$steps' : '—';
    final kcal =
        state.workoutCaloriesToday(now) +
        StepTracker.stepCalories(weight, steps);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _stat(context, '👣', stepsShown, 'steps', AppTheme.exercise),
          _stat(context, '🔥', '$kcal', 'kcal today', AppTheme.energy),
          _stat(context, '🏆', '${state.streak}', 'day streak', AppTheme.seed),
        ],
      ),
    );
  }

  Widget _stat(
    BuildContext context,
    String emoji,
    String value,
    String label,
    Color color,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        // Read as one phrase ("1,200 steps") instead of three fragments.
        child: Semantics(
          container: true,
          label: '$value $label',
          excludeSemantics: true,
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              Gap.xs,
              // Long values (and big system fonts) shrink instead of overflow.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- Medicines (tablets) ----------------

/// The health selling point, front and centre: the next tablet due today —
/// or a nudge to set reminders up. Tapping opens the medicine list.
class _MedicineCard extends StatelessWidget {
  const _MedicineCard();

  /// The next (medicine, dose) still due today, or null when none remain.
  (Medicine, DoseTime)? _nextDose(List<Medicine> meds, DateTime now) {
    (Medicine, DoseTime)? best;
    var bestMinutes = 24 * 60;
    for (final med in meds) {
      for (final d in med.doses) {
        final mins = d.hour * 60 + d.minute;
        final nowMins = now.hour * 60 + now.minute;
        if (mins >= nowMins && mins < bestMinutes) {
          bestMinutes = mins;
          best = (med, d);
        }
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final meds = state.medicines;
    final scheme = Theme.of(context).colorScheme;

    final Widget content;
    if (meds.isEmpty) {
      content = Row(
        children: [
          const Text('💊', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Never miss a tablet — set gentle medicine reminders '
              'with your own voice.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
        ],
      );
    } else {
      final next = _nextDose(meds, DateTime.now());
      final line = next == null
          ? 'All of today’s doses are behind you ✅'
          : '${next.$1.name} at '
                '${TimeOfDay(hour: next.$2.hour, minute: next.$2.minute).format(context)}'
                '${next.$1.alarmMode ? '  ⏰' : ''}';
      content = Row(
        children: [
          const Text('💊', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  next == null ? 'Medicines' : 'Next tablet',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  line,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MedicineListScreen())),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.rhythm.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.rhythm.withValues(alpha: 0.4)),
          ),
          child: content,
        ),
      ),
    );
  }
}

// ---------------- Today's plan ----------------

class _TodayPlanCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final today = state.todaysPlan(DateTime.now());

    if (state.weeklyPlan == null) {
      return _wrap(
        context,
        color: AppTheme.rhythm,
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const PlannerScreen())),
        child: Row(
          children: [
            const Icon(Icons.calendar_month_rounded, color: AppTheme.rhythm),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Tell me when you’re free — I’ll plan your week',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ],
        ),
      );
    }

    if (today == null) {
      return _wrap(
        context,
        color: AppTheme.nutrition,
        child: const Row(
          children: [
            Icon(Icons.self_improvement_rounded, color: AppTheme.nutrition),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Rest day — recovery is part of the plan 🌿',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }

    final time = TimeOfDay(
      hour: today.hour,
      minute: today.minute,
    ).format(context);
    return _wrap(
      context,
      color: AppTheme.exercise,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppTheme.exercise.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(today.part.icon, color: AppTheme.exercise, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Today’s plan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${today.part.label} • ${today.minutes} min • $time',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.exercise,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => WorkoutPlayerScreen(
                  routine: ExerciseLibrary.plannedRoutine(
                    today.part,
                    today.minutes,
                  ),
                  accent: AppTheme.exercise,
                ),
              ),
            ),
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }

  Widget _wrap(
    BuildContext context, {
    required Widget child,
    required Color color,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: onTap != null
                ? color.withValues(alpha: 0.1)
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ---------------- Mood check-in ----------------

const _moodLabels = {1: 'Low energy', 2: 'Okay', 3: 'High energy'};

class _MoodCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.todayMood(DateTime.now()) != null) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'How’s your energy today?',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final level in [1, 2, 3])
              IconButton(
                iconSize: 26,
                // Names the emoji for screen readers (and shows on long-press).
                tooltip: _moodLabels[level],
                onPressed: () => state.setMood(level, DateTime.now()),
                icon: Text(
                  MoodEntry.emojis[level]!,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Quick actions ----------------

class _QuickActions extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const _QuickActions({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    // Health first: tablets, daily rhythm and food lead; movement follows.
    final actions = <_Action>[
      _Action(
        '💊',
        'Tablets',
        AppTheme.rhythm,
        () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MedicineListScreen())),
      ),
      _Action('⏰', 'Rhythm', AppTheme.rhythm, () => onNavigate(1)),
      _Action('🥗', 'Eat well', AppTheme.nutrition, () => onNavigate(2)),
      _Action('🏃', 'Move & Mind', AppTheme.exercise, () => onNavigate(3)),
      _Action('🎮', 'Games', AppTheme.seed, () => showGamesHub(context)),
      _Action(
        '📅',
        'Plan week',
        AppTheme.energy,
        () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const PlannerScreen())),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.95,
        children: actions.map((a) => _tile(context, a)).toList(),
      ),
    );
  }

  Widget _tile(BuildContext context, _Action a) {
    return Material(
      color: a.color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: a.onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(a.emoji, style: const TextStyle(fontSize: 26)),
              Gap.xs,
              Flexible(
                child: Text(
                  a.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: a.color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action {
  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Action(this.emoji, this.label, this.color, this.onTap);
}
