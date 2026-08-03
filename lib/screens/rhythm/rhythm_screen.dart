import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../data/basic_reminders.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../home/home_shell.dart';
import 'care_reminder_screen.dart';
import 'medicine_list_screen.dart';

/// The Daily Rhythm pillar: caring, kind-toned reminders through the day.
/// Each reminder is a compact summary card that opens its own settings page,
/// so the list stays short no matter how much you turn on.
class RhythmScreen extends StatefulWidget {
  const RhythmScreen({super.key});

  @override
  State<RhythmScreen> createState() => _RhythmScreenState();
}

class _RhythmScreenState extends State<RhythmScreen> {
  @override
  void initState() {
    super.initState();
    // Re-check on open: the user may have changed it in Android Settings.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().refreshNotificationPermission();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          const PillarHeader(
            greeting: 'Small nudges, big habits',
            title: 'Daily Rhythm',
            accent: AppTheme.rhythm,
          ),
          Gap.s,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Kind reminders, never nagging. Tap one to set it up.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Gap.m,
          const _NotificationBanner(),
          const _CareSummaryCard(kind: CareKind.hydration),
          const _CareSummaryCard(kind: CareKind.screenBreak),
          const _CareSummaryCard(kind: CareKind.posture),
          const _MedicineSummaryCard(),
          Gap.m,
          _sectionHeader(context, '⏰ Daily basics'),
          ...kBasicReminders.map((r) => _BasicReminderTile(reminder: r)),
        ],
      ),
    );
  }
}

/// Shown when Android is blocking notifications — without this, every reminder
/// the user turns on would silently never arrive.
class _NotificationBanner extends StatelessWidget {
  const _NotificationBanner();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.notificationsEnabled != false) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.energy.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.energy.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notifications_off_rounded,
                  color: AppTheme.energy,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Reminders are switched off',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ],
            ),
            Gap.s,
            const Text(
              'Your phone is blocking Vyayam’s notifications, so none of the '
              'reminders below can reach you.',
              style: TextStyle(fontSize: 13),
            ),
            Gap.s,
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.energy,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                onPressed: () async {
                  final granted = await context
                      .read<AppState>()
                      .enableNotifications();
                  if (!granted) {
                    // Permanently denied — only Settings can undo it.
                    await openAppSettings();
                  }
                },
                child: const Text('Turn on reminders'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _sectionHeader(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
  child: Text(
    text,
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
  ),
);

/// Shared summary-card shell: emoji, title, status, and a chevron into a page.
Widget _summaryCard(
  BuildContext context, {
  required String emoji,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
  Widget? badge,
}) {
  final scheme = Theme.of(context).colorScheme;
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(subtitle, style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
            if (badge != null) ...[badge, const SizedBox(width: 6)],
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    ),
  );
}

Widget _onOffBadge(bool on) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  decoration: BoxDecoration(
    color: (on ? AppTheme.rhythm : Colors.grey).withValues(alpha: 0.16),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Text(
    on ? 'On' : 'Off',
    style: TextStyle(
      color: on ? AppTheme.rhythm : Colors.grey,
      fontWeight: FontWeight.w800,
      fontSize: 12,
    ),
  ),
);

class _CareSummaryCard extends StatelessWidget {
  final CareKind kind;
  const _CareSummaryCard({required this.kind});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final (emoji, title, on, count, off) = switch (kind) {
      CareKind.hydration => (
        '💧',
        'Water breaks',
        state.hydration.enabled,
        state.hydration.times().length,
        'Frequent sips through the day',
      ),
      CareKind.screenBreak => (
        '👀',
        'Off-screen breaks',
        state.screenBreak.enabled,
        state.screenBreak.times().length,
        'For desk work — rest eyes, stretch',
      ),
      CareKind.posture => (
        '🪑',
        'Posture check-ins',
        state.posture.enabled,
        state.posture.times().length,
        '“Sit tall” nudges while you work',
      ),
    };

    return _summaryCard(
      context,
      emoji: emoji,
      title: title,
      subtitle: on ? '$count gentle nudges a day' : off,
      badge: _onOffBadge(on),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => CareReminderScreen(kind: kind))),
    );
  }
}

class _MedicineSummaryCard extends StatelessWidget {
  const _MedicineSummaryCard();

  @override
  Widget build(BuildContext context) {
    final meds = context.watch<AppState>().medicines;
    return _summaryCard(
      context,
      emoji: '💊',
      title: 'Medicine reminders',
      subtitle: meds.isEmpty
          ? 'For you or the elders at home'
          : '${meds.length} added — tap to manage',
      badge: meds.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.rhythm.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${meds.length}',
                style: const TextStyle(
                  color: AppTheme.rhythm,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const MedicineListScreen())),
    );
  }
}

// ---------------- Simple daily basics (snack / move / sleep) ----------------
// The catalog lives in data/basic_reminders.dart, shared with AppState so a
// backup restore can re-register the enabled ones.

class _BasicReminderTile extends StatelessWidget {
  final BasicReminder reminder;
  const _BasicReminderTile({required this.reminder});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final enabled = state.reminderEnabled(reminder.key);
    final hour = state.reminderHour(reminder.key, reminder.defaultHour);
    final minute = state.reminderMinute(reminder.key, reminder.defaultMinute);
    final time = TimeOfDay(hour: hour, minute: minute);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Text(reminder.emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        reminder.body,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: enabled,
                  onChanged: (v) => state.toggleReminder(
                    key: reminder.key,
                    enabled: v,
                    hour: hour,
                    minute: minute,
                    title: '${reminder.emoji} ${reminder.title}',
                    body: reminder.body,
                  ),
                ),
              ],
            ),
            if (enabled)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.access_time, size: 18),
                  label: Text('Every day at ${time.format(context)}'),
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: time,
                    );
                    if (picked != null && context.mounted) {
                      await state.updateReminderTime(
                        key: reminder.key,
                        hour: picked.hour,
                        minute: picked.minute,
                        title: '${reminder.emoji} ${reminder.title}',
                        body: reminder.body,
                      );
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
