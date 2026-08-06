import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/goal.dart';
import '../../models/checkins.dart';
import '../../models/session_record.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final now = DateTime.now();
    final week = state.totalsSince(now.subtract(const Duration(days: 7)));
    final month = state.totalsSince(now.subtract(const Duration(days: 30)));
    final history = state.history;

    return Scaffold(
      appBar: AppBar(title: const Text('Your progress')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _goalSection(context, state, now),
          Gap.l,
          const Text(
            'This week',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Gap.s,
          _totalsRow(context, week),
          Gap.l,
          const Text(
            'Last 30 days',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Gap.s,
          _totalsRow(context, month),
          Gap.l,
          _weightSection(context, state),
          Gap.l,
          _moodWeek(context, state),
          Gap.l,
          const Text(
            'Recent sessions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Gap.s,
          if (history.isEmpty)
            Text(
              'No sessions yet — finish a workout to see it here.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          else
            ...history.take(15).map((s) => _historyTile(context, s)),
        ],
      ),
    );
  }

  Widget _goalSection(BuildContext context, AppState state, DateTime now) {
    final goal = state.goal;
    if (goal == null) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: AppTheme.exercise),
        icon: const Icon(Icons.flag_rounded),
        label: const Text('Set a 1 or 3-month goal'),
        onPressed: () => _openGoalSheet(context, state),
      );
    }
    final value = state.goalProgressValue(now);
    final pct = (value / goal.target).clamp(0.0, 1.0);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${goal.metric.label} in ${goal.durationDays ~/ 30} month'
                '${goal.durationDays ~/ 30 > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _openGoalSheet(context, state),
                child: const Text('Change'),
              ),
            ],
          ),
          Gap.xs,
          SizedBox(
            height: 120,
            width: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 120,
                  width: 120,
                  child: CircularProgressIndicator(
                    value: pct,
                    strokeWidth: 12,
                    color: AppTheme.exercise,
                    backgroundColor: AppTheme.exercise.withValues(alpha: 0.15),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(pct * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${value.round()}/${goal.target}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Gap.s,
          Center(
            child: Text(
              '${goal.daysLeft(now)} days left of ${goal.durationDays}',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalsRow(
    BuildContext context,
    ({int sessions, int calories, int minutes}) t,
  ) {
    return Row(
      children: [
        _totalTile(
          context,
          '${t.sessions}',
          'workouts',
          Icons.check_circle_rounded,
        ),
        const SizedBox(width: 12),
        _totalTile(
          context,
          '${t.calories}',
          'kcal',
          Icons.local_fire_department_rounded,
        ),
        const SizedBox(width: 12),
        _totalTile(context, '${t.minutes}', 'minutes', Icons.timer_rounded),
      ],
    );
  }

  Widget _totalTile(
    BuildContext context,
    String value,
    String label,
    IconData icon,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.exercise, size: 22),
            Gap.xs,
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  /// Weight trend: log weekly, chart the journey, keep calorie math honest
  /// (each log also updates the profile weight).
  Widget _weightSection(BuildContext context, AppState state) {
    final log = state.weightLog;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Weight',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            TextButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Log weight'),
              onPressed: () => _openWeightDialog(context, state),
            ),
          ],
        ),
        if (log.isEmpty)
          Text(
            'Log weekly to see your trend — it also keeps your calorie '
            'targets accurate.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          )
        else ...[
          Builder(
            builder: (context) {
              final latest = log.first.kg;
              final oldest = log.last.kg;
              final delta = latest - oldest;
              final deltaStr =
                  '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg';
              return Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${latest.toStringAsFixed(1)} kg',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.rhythm.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$deltaStr since first log',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.rhythm,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          if (log.length >= 2) ...[
            Gap.s,
            SizedBox(
              height: 110,
              width: double.infinity,
              child: CustomPaint(
                painter: _WeightChartPainter(
                  entries: log.reversed.toList(), // oldest → newest
                  color: AppTheme.rhythm,
                  gridColor: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  void _openWeightDialog(BuildContext context, AppState state) {
    final ctrl = TextEditingController(
      text: state.profile?.weightKg.toStringAsFixed(1) ?? '',
    );
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Log weight'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            suffixText: 'kg',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final kg = double.tryParse(ctrl.text.trim());
              if (kg == null || kg < 25 || kg > 250) return;
              state.addWeight(kg, DateTime.now());
              Navigator.of(dialogCtx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(
      // Deferred: the dialog's exit animation still uses the controller.
      () => Future.delayed(const Duration(seconds: 1), ctrl.dispose),
    );
  }

  /// The last 7 days of one-tap energy check-ins.
  Widget _moodWeek(BuildContext context, AppState state) {
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Energy this week',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        Gap.s,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (i) {
            final day = now.subtract(Duration(days: 6 - i));
            MoodEntry? entry;
            for (final m in state.moodLog) {
              if (isSameDay(m.date, day)) {
                entry = m;
                break;
              }
            }
            return Column(
              children: [
                Text(
                  entry?.emoji ?? '·',
                  style: TextStyle(
                    fontSize: entry == null ? 18 : 22,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Gap.xs,
                Text(
                  dayLetters[day.weekday - 1],
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _historyTile(BuildContext context, SessionRecord s) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.fitness_center_rounded,
              color: AppTheme.exercise,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    _dateLabel(s.date),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${s.calories} kcal',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.exercise,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final ap = d.hour < 12 ? 'AM' : 'PM';
    return '${d.day} ${months[d.month - 1]}, $h:${d.minute.toString().padLeft(2, '0')} $ap';
  }

  void _openGoalSheet(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _GoalSheet(
        current: state.goal,
        onSave: (g) {
          state.setGoal(g);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

/// Minimal line chart of the last weight entries (oldest → newest).
class _WeightChartPainter extends CustomPainter {
  final List<WeightEntry> entries;
  final Color color;
  final Color gridColor;

  _WeightChartPainter({
    required this.entries,
    required this.color,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final data = entries.length > 12
        ? entries.sublist(entries.length - 12)
        : entries;
    if (data.length < 2) return;

    var minKg = data.first.kg, maxKg = data.first.kg;
    for (final e in data) {
      if (e.kg < minKg) minKg = e.kg;
      if (e.kg > maxKg) maxKg = e.kg;
    }
    // Pad the range so a flat line doesn't sit on an edge.
    final pad = ((maxKg - minKg) * 0.2).clamp(0.5, 5.0);
    minKg -= pad;
    maxKg += pad;

    const inset = 6.0;
    final w = size.width - inset * 2;
    final h = size.height - inset * 2;
    Offset pt(int i) => Offset(
      inset + w * i / (data.length - 1),
      inset + h * (1 - (data[i].kg - minKg) / (maxKg - minKg)),
    );

    // Grid: three light horizontal lines.
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = inset + h * f;
      canvas.drawLine(Offset(inset, y), Offset(inset + w, y), grid);
    }

    // Soft fill under the line.
    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < data.length; i++) {
      line.lineTo(pt(i).dx, pt(i).dy);
    }
    final fill = Path.from(line)
      ..lineTo(pt(data.length - 1).dx, inset + h)
      ..lineTo(pt(0).dx, inset + h)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: 0.10));

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Dots, with the latest emphasized.
    for (var i = 0; i < data.length; i++) {
      canvas.drawCircle(
        pt(i),
        i == data.length - 1 ? 5 : 3,
        Paint()..color = color,
      );
      if (i == data.length - 1) {
        canvas.drawCircle(
          pt(i),
          8,
          Paint()..color = color.withValues(alpha: 0.25),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WeightChartPainter old) =>
      old.entries != entries || old.color != color;
}

/// Bottom sheet to configure a goal.
class _GoalSheet extends StatefulWidget {
  final Goal? current;
  final void Function(Goal) onSave;
  const _GoalSheet({required this.current, required this.onSave});

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  late GoalMetric _metric = widget.current?.metric ?? GoalMetric.sessions;
  late int _months = (widget.current?.durationDays ?? 30) ~/ 30;
  late double _target = (widget.current?.target ?? 20).toDouble();

  ({double min, double max, double step, int def}) get _range =>
      switch (_metric) {
        GoalMetric.sessions => (min: 4, max: 90, step: 1, def: 20),
        GoalMetric.calories => (min: 1000, max: 40000, step: 500, def: 8000),
        GoalMetric.minutes => (min: 60, max: 3000, step: 30, def: 600),
      };

  @override
  Widget build(BuildContext context) {
    final r = _range;
    _target = _target.clamp(r.min, r.max);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Set your goal',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Gap.m,
          const Text('Track', style: TextStyle(fontWeight: FontWeight.w600)),
          Gap.s,
          Wrap(
            spacing: 8,
            children: GoalMetric.values.map((m) {
              return ChoiceChip(
                label: Text(m.label),
                selected: _metric == m,
                onSelected: (_) => setState(() {
                  _metric = m;
                  _target = _range.def.toDouble();
                }),
              );
            }).toList(),
          ),
          Gap.l,
          const Text('Over', style: TextStyle(fontWeight: FontWeight.w600)),
          Gap.s,
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('1 month')),
              ButtonSegment(value: 3, label: Text('3 months')),
            ],
            selected: {_months},
            onSelectionChanged: (s) => setState(() => _months = s.first),
          ),
          Gap.l,
          Row(
            children: [
              const Text(
                'Target',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                '${_target.round()} ${_metric.unit}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: _target,
            min: r.min,
            max: r.max,
            divisions: ((r.max - r.min) / r.step).round(),
            onChanged: (v) => setState(() => _target = v),
          ),
          Gap.s,
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.exercise,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () {
              // Editing an existing goal of the same metric keeps its start
              // date — raising a target mid-way shouldn't zero the progress.
              final current = widget.current;
              final keepStart = current != null && current.metric == _metric;
              widget.onSave(
                Goal(
                  metric: _metric,
                  target: _target.round(),
                  durationDays: _months * 30,
                  startDate: keepStart ? current.startDate : DateTime.now(),
                ),
              );
            },
            child: const Text('Save goal'),
          ),
        ],
      ),
    );
  }
}
