import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/exercise_library.dart';
import '../../models/weekly_plan.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

/// "Suggest my week": the user says which days they're free, at what time and
/// for how long — the app generates a balanced, no-equipment week and reminds
/// them at their free time each chosen day.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  late final Set<int> _weekdays;
  late TimeOfDay _time;
  late int _minutes;

  @override
  void initState() {
    super.initState();
    final existing = context.read<AppState>().weeklyPlan;
    if (existing != null && existing.days.isNotEmpty) {
      _weekdays = existing.days.map((d) => d.weekday).toSet();
      _time = TimeOfDay(
        hour: existing.days.first.hour,
        minute: existing.days.first.minute,
      );
      _minutes = existing.days.first.minutes;
    } else {
      _weekdays = {1, 3, 5}; // Mon / Wed / Fri starter
      _time = const TimeOfDay(hour: 7, minute: 0);
      _minutes = 10;
    }
  }

  WeeklyPlan get _preview => WeeklyPlan.generate(
    weekdays: _weekdays.toList(),
    hour: _time.hour,
    minute: _time.minute,
    minutes: _minutes,
    now: DateTime.now(),
  );

  Future<void> _save() async {
    if (_weekdays.isEmpty) return;
    await context.read<AppState>().saveWeeklyPlan(_preview);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Week planned! I’ll remind you at your free time ✓'),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasPlan = context.watch<AppState>().weeklyPlan != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan my week'),
        actions: [
          if (hasPlan)
            TextButton(
              onPressed: () async {
                await context.read<AppState>().clearWeeklyPlan();
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Remove plan'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Tell me when you’re free — I’ll build a balanced, no-equipment '
            'week and nudge you at that time.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          _title('Which days are you free?'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(7, (i) {
              final wd = i + 1;
              final selected = _weekdays.contains(wd);
              return FilterChip(
                label: Text(PlannedDay.dayNames[i]),
                selected: selected,
                selectedColor: AppTheme.exercise.withValues(alpha: 0.85),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : null,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() {
                  selected ? _weekdays.remove(wd) : _weekdays.add(wd);
                }),
              );
            }),
          ),
          _title('What time works?'),
          OutlinedButton.icon(
            icon: const Icon(Icons.access_time_rounded),
            label: Text(
              _time.format(context),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            onPressed: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: _time,
              );
              if (picked != null) setState(() => _time = picked);
            },
          ),
          _title('How many minutes?'),
          Wrap(
            spacing: 8,
            children: [5, 10, 15, 20, 30].map((m) {
              return ChoiceChip(
                label: Text('$m min'),
                selected: _minutes == m,
                onSelected: (_) => setState(() => _minutes = m),
              );
            }).toList(),
          ),
          _title('Your week'),
          if (_weekdays.isEmpty)
            Text(
              'Pick at least one day above.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            )
          else
            ..._preview.days.map((d) => _dayTile(context, d)),
          Gap.l,
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.exercise),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Save my week'),
            onPressed: _weekdays.isEmpty ? null : _save,
          ),
        ],
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
  );

  Widget _dayTile(BuildContext context, PlannedDay d) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                d.dayLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.exercise,
                ),
              ),
            ),
            Icon(d.part.icon, size: 19, color: scheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${d.part.label} • ${d.minutes} min',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              TimeOfDay(hour: d.hour, minute: d.minute).format(context),
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
