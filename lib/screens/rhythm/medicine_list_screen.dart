import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../models/care_reminders.dart';
import '../../providers/app_state.dart';
import '../../services/voice_note_service.dart';
import '../../theme/app_theme.dart';

/// A dedicated page for managing medicine reminders. Kept off the Rhythm tab
/// so a long list (up to [Medicine.maxMedicines]) never crowds that screen.
class MedicineListScreen extends StatefulWidget {
  const MedicineListScreen({super.key});

  @override
  State<MedicineListScreen> createState() => _MedicineListScreenState();
}

class _MedicineListScreenState extends State<MedicineListScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Re-register all doses on open: migrates entries scheduled by older
    // builds (whose stored notification config may be stale or broken) and
    // picks up a freshly granted exact-alarm permission.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().reapplyMedicines();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Coming back from the system "Alarms & reminders" grant: reschedule so
    // alarm-mode doses pick up exact timing (doses registered before the
    // grant stay inexact otherwise), and refresh the status card.
    if (s == AppLifecycleState.resumed && mounted) {
      context.read<AppState>().reapplyMedicines();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final meds = state.medicines;
    final full = meds.length >= Medicine.maxMedicines;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicine reminders'),
        actions: [
          IconButton(
            tooltip: 'Test the alarm',
            icon: const Icon(Icons.notification_add_outlined),
            onPressed: () async {
              final ok = await state.sendTestAlarm();
              if (!context.mounted) return;
              setState(() {}); // refresh the status card
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Test sent! One alarm rings now, another in '
                              '1 minute — lock the screen to check it.'
                        : 'Android is blocking notifications for Vyayam — '
                              'fix it in the status card below.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add medicine'),
        backgroundColor: full
            ? Theme.of(context).disabledColor
            : AppTheme.rhythm,
        onPressed: full ? null : () => _openEditSheet(context, state),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const _NotificationStatusCard(),
          Gap.m,
          if (meds.isEmpty)
            _empty(context)
          else ...[
            Text(
              'Gentle reminders for you or the elders at home. '
              '${meds.length} of ${Medicine.maxMedicines} added.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Gap.m,
            ...meds.asMap().entries.map(
              (e) => _MedicineTile(index: e.key, medicine: e.value),
            ),
          ],
        ],
      ),
    );
  }

  Widget _empty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💊', style: TextStyle(fontSize: 56)),
            Gap.m,
            const Text(
              'No medicines yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Gap.s,
            Text(
              'Add a medicine and the times to take it — Vyayam will remind you '
              'every day, right on time.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live health check of the notification chain on THIS device, with one-tap
/// fixes — so "why is nothing ringing" is answerable without a computer.
class _NotificationStatusCard extends StatelessWidget {
  const _NotificationStatusCard();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return FutureBuilder(
      future: state.notificationDiagnostics(),
      builder: (context, snap) {
        final d = snap.data;
        if (d == null) return const SizedBox.shrink();
        final allGood = d.ready && d.enabled && d.exact;
        final tone = allGood ? Colors.green : Colors.orange;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tone.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alarm health check',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              Gap.s,
              _row(
                ok: d.ready,
                text: d.ready
                    ? 'Notification system started'
                    : 'Notification system failed to start',
              ),
              _row(
                ok: d.enabled,
                text: d.enabled
                    ? 'Android allows Vyayam notifications'
                    : 'Android is blocking Vyayam notifications',
                action: d.enabled ? null : ('Fix', () => openAppSettings()),
              ),
              _row(
                ok: d.exact,
                text: d.exact
                    ? 'Exact alarm times allowed'
                    : 'Exact alarm times not allowed',
                action: d.exact
                    ? null
                    : ('Allow', () => state.requestExactAlarms()),
              ),
              _row(
                ok: d.pending > 0,
                text: d.pending > 0
                    ? '${d.pending} reminder${d.pending == 1 ? '' : 's'} '
                          'queued with Android'
                    : d.pending == 0
                    ? 'Nothing queued yet — add a medicine or tap the bell'
                    : 'Could not read the reminder queue',
              ),
              if (!allGood) ...[
                Gap.s,
                Text(
                  'Also check: Settings → Battery → allow Vyayam to run in '
                  'the background (some phones silently kill reminders).',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _row({
    required bool ok,
    required String text,
    (String, VoidCallback)? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(ok ? '✅' : '⚠️', style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
          if (action != null)
            TextButton(onPressed: action.$2, child: Text(action.$1)),
        ],
      ),
    );
  }
}

class _MedicineTile extends StatelessWidget {
  final int index;
  final Medicine medicine;
  const _MedicineTile({required this.index, required this.medicine});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final timesLabel = medicine.doses
        .map((d) => TimeOfDay(hour: d.hour, minute: d.minute).format(context))
        .join('  •  ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.rhythm.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.medication_rounded, color: AppTheme.rhythm),
          ),
          title: Text(
            medicine.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${medicine.alarmMode ? "⏰ Alarm · " : ""}'
            '${medicine.voicePath != null ? "🎤 Voice · " : ""}'
            '${medicine.doses.length}× daily  ·  $timesLabel',
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'edit') {
                _openEditSheet(
                  context,
                  state,
                  editIndex: index,
                  existing: medicine,
                );
              } else if (v == 'delete') {
                VoiceNoteService.instance.delete(medicine.voicePath);
                final updated = [...state.medicines]..removeAt(index);
                state.saveMedicines(updated);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Remove')),
            ],
          ),
          onTap: () => _openEditSheet(
            context,
            state,
            editIndex: index,
            existing: medicine,
          ),
        ),
      ),
    );
  }
}

/// Add or edit a medicine. When [existing] is given, the sheet pre-fills and
/// replaces the entry at [editIndex] on save.
void _openEditSheet(
  BuildContext context,
  AppState state, {
  int? editIndex,
  Medicine? existing,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _MedicineEditSheet(
      state: state,
      editIndex: editIndex,
      existing: existing,
    ),
  );
}

/// A proper StatefulWidget (not a StatefulBuilder closure) so the text
/// controller is disposed by the framework at the right moment — disposing it
/// in whenComplete runs during the sheet's exit animation and crashes.
class _MedicineEditSheet extends StatefulWidget {
  final AppState state;
  final int? editIndex;
  final Medicine? existing;
  const _MedicineEditSheet({
    required this.state,
    this.editIndex,
    this.existing,
  });

  @override
  State<_MedicineEditSheet> createState() => _MedicineEditSheetState();
}

class _MedicineEditSheetState extends State<_MedicineEditSheet> {
  late final TextEditingController _nameCtrl = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late List<DoseTime> _doses = widget.existing != null
      ? [...widget.existing!.doses]
      : [const DoseTime(8, 0)];
  late bool _alarmMode = widget.existing?.alarmMode ?? false;
  late String? _voicePath = widget.existing?.voicePath;
  bool _recording = false;
  final _voice = VoiceNoteService.instance;

  @override
  void dispose() {
    _nameCtrl.dispose();
    // Sheet dismissed mid-recording: stop and discard the half-taken clip.
    if (_voice.isRecording) {
      _voice.stopRecording().then(_voice.delete);
    }
    _voice.stopPlayback();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      final p = await _voice.stopRecording();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _voicePath = p;
      });
    } else {
      final ok = await _voice.startRecording();
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is needed to record.'),
          ),
        );
        return;
      }
      setState(() => _recording = true);
    }
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    // Replacing or clearing the voice note orphans the old file.
    final old = widget.existing?.voicePath;
    if (old != null && old != _voicePath) _voice.delete(old);
    final med = Medicine(
      name: name,
      doses: _doses,
      alarmMode: _alarmMode,
      voicePath: _voicePath,
    );
    final updated = [...widget.state.medicines];
    final i = widget.editIndex;
    if (i != null && i < updated.length) {
      updated[i] = med;
    } else {
      updated.add(med);
    }
    widget.state.saveMedicines(updated);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            editing ? 'Edit medicine' : 'Add medicine',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Gap.m,
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Medicine name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.medication_outlined),
            ),
          ),
          Gap.m,
          const Text(
            'Times each day',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          Gap.s,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._doses.asMap().entries.map(
                (e) => InputChip(
                  label: Text(
                    TimeOfDay(
                      hour: e.value.hour,
                      minute: e.value.minute,
                    ).format(context),
                  ),
                  onPressed: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: e.value.hour,
                        minute: e.value.minute,
                      ),
                    );
                    if (t != null && mounted) {
                      setState(
                        () => _doses[e.key] = DoseTime(t.hour, t.minute),
                      );
                    }
                  },
                  onDeleted: _doses.length > 1
                      ? () => setState(() => _doses.removeAt(e.key))
                      : null,
                ),
              ),
              if (_doses.length < Medicine.maxDoses)
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('Add time'),
                  onPressed: () => setState(
                    () => _doses = [..._doses, const DoseTime(20, 0)],
                  ),
                ),
            ],
          ),
          Gap.m,
          const Text(
            '🎤 Voice note',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            'A familiar voice is hard to ignore — record one live or pick '
            'an audio file. It plays when the reminder is tapped.',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Gap.s,
          Wrap(
            spacing: 8,
            children: [
              if (_voicePath == null) ...[
                FilledButton.tonalIcon(
                  icon: Icon(
                    _recording ? Icons.stop_rounded : Icons.mic_rounded,
                    color: _recording ? Colors.red : null,
                  ),
                  label: Text(_recording ? 'Stop recording' : 'Record'),
                  onPressed: _toggleRecording,
                ),
                if (!_recording)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.folder_open_rounded),
                    label: const Text('From storage'),
                    onPressed: () async {
                      final p = await _voice.pickFromStorage();
                      if (p != null && mounted) {
                        setState(() => _voicePath = p);
                      }
                    },
                  ),
              ] else ...[
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Play'),
                  onPressed: () => _voice.play(_voicePath!),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Remove'),
                  onPressed: () async {
                    await _voice.stopPlayback();
                    await _voice.delete(_voicePath);
                    if (mounted) setState(() => _voicePath = null);
                  },
                ),
              ],
            ],
          ),
          Gap.m,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _alarmMode,
            onChanged: (v) => setState(() => _alarmMode = v),
            title: const Text(
              '⏰ Ring like an alarm',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Louder alarm sound, exactly on time, wakes the screen — '
              'for doses that must not be missed.',
            ),
          ),
          Gap.m,
          FilledButton(
            onPressed: _save,
            child: Text(editing ? 'Save changes' : 'Save medicine'),
          ),
        ],
      ),
    );
  }
}
