import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/care_reminders.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

/// A dedicated page for managing medicine reminders. Kept off the Rhythm tab
/// so a long list (up to [Medicine.maxMedicines]) never crowds that screen.
class MedicineListScreen extends StatelessWidget {
  const MedicineListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final meds = state.medicines;
    final full = meds.length >= Medicine.maxMedicines;

    return Scaffold(
      appBar: AppBar(title: const Text('Medicine reminders')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add medicine'),
        backgroundColor: full
            ? Theme.of(context).disabledColor
            : AppTheme.rhythm,
        onPressed: full ? null : () => _openEditSheet(context, state),
      ),
      body: meds.isEmpty
          ? _empty(context)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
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
          subtitle: Text('${medicine.doses.length}× daily  ·  $timesLabel'),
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
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  var doses = existing != null
      ? [...existing.doses]
      : <DoseTime>[const DoseTime(8, 0)];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              existing == null ? 'Add medicine' : 'Edit medicine',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Gap.m,
            TextField(
              controller: nameCtrl,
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
                ...doses.asMap().entries.map(
                  (e) => InputChip(
                    label: Text(
                      TimeOfDay(
                        hour: e.value.hour,
                        minute: e.value.minute,
                      ).format(ctx),
                    ),
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay(
                          hour: e.value.hour,
                          minute: e.value.minute,
                        ),
                      );
                      if (t != null) {
                        setSheet(
                          () => doses[e.key] = DoseTime(t.hour, t.minute),
                        );
                      }
                    },
                    onDeleted: doses.length > 1
                        ? () => setSheet(() => doses.removeAt(e.key))
                        : null,
                  ),
                ),
                if (doses.length < Medicine.maxDoses)
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('Add time'),
                    onPressed: () => setSheet(
                      () => doses = [...doses, const DoseTime(20, 0)],
                    ),
                  ),
              ],
            ),
            Gap.l,
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final med = Medicine(name: name, doses: doses);
                final updated = [...state.medicines];
                if (editIndex != null && editIndex < updated.length) {
                  updated[editIndex] = med;
                } else {
                  updated.add(med);
                }
                state.saveMedicines(updated);
                Navigator.of(sheetCtx).pop();
              },
              child: Text(existing == null ? 'Save medicine' : 'Save changes'),
            ),
          ],
        ),
      ),
    ),
  ).whenComplete(nameCtrl.dispose);
}
