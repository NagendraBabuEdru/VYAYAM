import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

enum CareKind { hydration, screenBreak, posture }

/// One reminder's full settings on its own page — enable, frequency and the
/// daily window — instead of expanding inline on the Rhythm tab. Reads and
/// writes live [AppState] so it stays in sync.
class CareReminderScreen extends StatelessWidget {
  final CareKind kind;
  const CareReminderScreen({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final d = _dataFor(context, state, kind);

    return Scaffold(
      appBar: AppBar(title: Text(d.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Row(
            children: [
              Text(d.emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  d.description,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          Gap.l,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Theme.of(
                  context,
                ).colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Turn on reminders',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                d.enabled
                    ? '${d.count} nudges a day'
                    : 'Off — flip to schedule them',
              ),
              value: d.enabled,
              onChanged: d.onEnabled,
            ),
          ),
          if (d.enabled) ...[
            Gap.l,
            Text(
              'Every',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Gap.s,
            Wrap(
              spacing: 8,
              children: d.options
                  .map(
                    (o) => ChoiceChip(
                      label: Text(d.optionLabel(o)),
                      selected: d.interval == o,
                      onSelected: (_) => d.onInterval(o),
                    ),
                  )
                  .toList(),
            ),
            Gap.l,
            Text(
              'Between',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Gap.s,
            _WindowRow(
              startHour: d.startHour,
              endHour: d.endHour,
              onStart: d.onStart,
              onEnd: d.onEnd,
            ),
            if (d.tip != null) ...[
              Gap.l,
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: d.accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: d.accent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        d.tip!,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  _CareData _dataFor(BuildContext context, AppState state, CareKind kind) {
    switch (kind) {
      case CareKind.hydration:
        final c = state.hydration;
        return _CareData(
          title: 'Water breaks',
          emoji: '💧',
          description:
              'Frequent gentle sips through the day keep energy and focus up.',
          accent: AppTheme.rhythm,
          enabled: c.enabled,
          onEnabled: (v) => state.setHydration(c.copyWith(enabled: v)),
          options: const [1, 2, 3],
          optionLabel: (h) => '$h hr',
          interval: c.intervalHours,
          onInterval: (h) => state.setHydration(c.copyWith(intervalHours: h)),
          startHour: c.startHour,
          endHour: c.endHour,
          onStart: (h) => state.setHydration(c.copyWith(startHour: h)),
          onEnd: (h) => state.setHydration(c.copyWith(endHour: h)),
          count: c.times().length,
        );
      case CareKind.screenBreak:
        final c = state.screenBreak;
        return _CareData(
          title: 'Off-screen breaks',
          emoji: '👀',
          description:
              'For desk work — rest the eyes, stretch and stand up regularly.',
          tip:
              'Look at something ~6 m away for 20 seconds — it relaxes the '
              'eye muscles.',
          accent: AppTheme.rhythm,
          enabled: c.enabled,
          onEnabled: (v) => state.setScreenBreak(c.copyWith(enabled: v)),
          options: const [30, 45, 60, 90],
          optionLabel: (m) => '$m min',
          interval: c.intervalMinutes,
          onInterval: (m) =>
              state.setScreenBreak(c.copyWith(intervalMinutes: m)),
          startHour: c.startHour,
          endHour: c.endHour,
          onStart: (h) => state.setScreenBreak(c.copyWith(startHour: h)),
          onEnd: (h) => state.setScreenBreak(c.copyWith(endHour: h)),
          count: c.times().length,
        );
      case CareKind.posture:
        final c = state.posture;
        return _CareData(
          title: 'Posture check-ins',
          emoji: '🪑',
          description: 'Gentle “sit tall” nudges while you work.',
          accent: AppTheme.rhythm,
          enabled: c.enabled,
          onEnabled: (v) => state.setPosture(c.copyWith(enabled: v)),
          options: const [1, 2, 3, 4],
          optionLabel: (h) => '$h hr',
          interval: c.intervalHours,
          onInterval: (h) => state.setPosture(c.copyWith(intervalHours: h)),
          startHour: c.startHour,
          endHour: c.endHour,
          onStart: (h) => state.setPosture(c.copyWith(startHour: h)),
          onEnd: (h) => state.setPosture(c.copyWith(endHour: h)),
          count: c.times().length,
        );
    }
  }
}

class _CareData {
  final String title;
  final String emoji;
  final String description;
  final String? tip;
  final Color accent;
  final bool enabled;
  final ValueChanged<bool> onEnabled;
  final List<int> options;
  final String Function(int) optionLabel;
  final int interval;
  final ValueChanged<int> onInterval;
  final int startHour;
  final int endHour;
  final ValueChanged<int> onStart;
  final ValueChanged<int> onEnd;
  final int count;

  _CareData({
    required this.title,
    required this.emoji,
    required this.description,
    this.tip,
    required this.accent,
    required this.enabled,
    required this.onEnabled,
    required this.options,
    required this.optionLabel,
    required this.interval,
    required this.onInterval,
    required this.startHour,
    required this.endHour,
    required this.onStart,
    required this.onEnd,
    required this.count,
  });
}

class _WindowRow extends StatelessWidget {
  final int startHour;
  final int endHour;
  final ValueChanged<int> onStart;
  final ValueChanged<int> onEnd;
  const _WindowRow({
    required this.startHour,
    required this.endHour,
    required this.onStart,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    Future<void> pick(
      int current,
      ValueChanged<int> apply, {
      required bool isStart,
    }) async {
      final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: current, minute: 0),
      );
      if (t == null || !context.mounted) return;
      // An inverted window silently produces zero reminder slots while the
      // toggle still shows "on" — reject it with feedback instead.
      final valid = isStart ? t.hour < endHour : t.hour > startHour;
      if (!valid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The window must end after it starts.')),
        );
        return;
      }
      apply(t.hour);
    }

    String fmt(int h) => TimeOfDay(hour: h, minute: 0).format(context);
    return Row(
      children: [
        const Text('From', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: () => pick(startHour, onStart, isStart: true),
          child: Text(fmt(startHour)),
        ),
        const SizedBox(width: 12),
        const Text('to', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: () => pick(endHour, onEnd, isStart: false),
          child: Text(fmt(endHour)),
        ),
      ],
    );
  }
}
