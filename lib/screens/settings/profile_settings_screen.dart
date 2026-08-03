import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/profile.dart';
import '../../models/equipment.dart';
import '../../providers/app_state.dart';
import '../../providers/step_tracker.dart';
import '../../theme/app_theme.dart';
import 'backup_screen.dart';

/// Edit everything set during onboarding — body stats, goal, activity,
/// home equipment — plus the daily step target. Changes apply immediately to
/// calorie targets, meal plans and workout calorie estimates.
class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late final Profile _original;
  late final TextEditingController _nameCtrl;
  late Gender _gender;
  late FitnessGoal _goal;
  late ActivityLevel _activity;
  late double _age;
  late double _height;
  late double _weight;
  late Set<Equipment> _equipment;
  late double _stepGoal;

  @override
  void initState() {
    super.initState();
    _original = context.read<AppState>().profile!;
    _nameCtrl = TextEditingController(text: _original.name);
    _gender = _original.gender;
    _goal = _original.goal;
    _activity = _original.activity;
    _age = _original.age.toDouble();
    _height = _original.heightCm;
    _weight = _original.weightKg;
    _equipment = {..._original.equipment};
    _stepGoal = context.read<StepTracker>().goal.toDouble();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  /// The profile as currently edited (used for live target preview + saving).
  Profile get _edited => _original.copyWith(
    name: _nameCtrl.text.trim().isEmpty ? 'Friend' : _nameCtrl.text.trim(),
    gender: _gender,
    goal: _goal,
    activity: _activity,
    age: _age.round(),
    heightCm: _height,
    weightKg: _weight,
    equipment: _equipment.isEmpty ? {Equipment.bodyweight} : _equipment,
  );

  Future<void> _save() async {
    await context.read<AppState>().saveProfile(_edited);
    if (!mounted) return;
    await context.read<StepTracker>().setDailyGoal(_stepGoal.round());
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile updated ✓')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _sectionTitle('Your name'),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          _sectionTitle('You are'),
          Wrap(
            spacing: 8,
            children: Gender.values
                .map(
                  (g) => ChoiceChip(
                    label: Text(g.label),
                    selected: _gender == g,
                    onSelected: (_) => setState(() => _gender = g),
                  ),
                )
                .toList(),
          ),
          _sectionTitle('Body'),
          _slider(
            'Age',
            _age,
            12,
            90,
            '${_age.round()} yrs',
            (v) => setState(() => _age = v),
          ),
          _slider(
            'Height',
            _height,
            120,
            210,
            '${_height.round()} cm',
            (v) => setState(() => _height = v),
          ),
          _slider(
            'Weight',
            _weight,
            30,
            150,
            '${_weight.round()} kg',
            (v) => setState(() => _weight = v),
          ),
          _sectionTitle('Main goal'),
          Wrap(
            spacing: 8,
            children: FitnessGoal.values
                .map(
                  (g) => ChoiceChip(
                    label: Text(g.label),
                    selected: _goal == g,
                    onSelected: (_) => setState(() => _goal = g),
                  ),
                )
                .toList(),
          ),
          _sectionTitle('Day-to-day activity'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ActivityLevel.values
                .map(
                  (a) => ChoiceChip(
                    label: Text(a.label),
                    selected: _activity == a,
                    onSelected: (_) => setState(() => _activity = a),
                  ),
                )
                .toList(),
          ),
          _sectionTitle('Home equipment'),
          Text(
            'Weights raise the calorie estimate on weighted moves.',
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Gap.s,
          ...Equipment.values.map(_equipmentTile),
          _sectionTitle('Daily step target'),
          _slider(
            'Steps',
            _stepGoal,
            2000,
            20000,
            '${_stepGoal.round()}',
            (v) => setState(() => _stepGoal = v),
          ),
          Gap.m,
          _targetsPreview(context),
          Gap.l,
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.exercise),
            onPressed: _save,
            child: const Text('Save changes'),
          ),
          Gap.l,
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.backup_outlined),
            title: const Text(
              'Backup & restore',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Save your data, move it to a new phone, or delete it',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const BackupScreen())),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
  );

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    String display,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              display,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(value: value, min: min, max: max, onChanged: onChanged),
      ],
    );
  }

  Widget _equipmentTile(Equipment e) {
    final selected = _equipment.contains(e);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() {
          if (e == Equipment.bodyweight) {
            _equipment
              ..clear()
              ..add(Equipment.bodyweight);
          } else {
            _equipment.remove(Equipment.bodyweight);
            selected ? _equipment.remove(e) : _equipment.add(e);
            if (_equipment.isEmpty) _equipment.add(Equipment.bodyweight);
          }
        }),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
            color: selected
                ? scheme.primaryContainer.withValues(alpha: 0.35)
                : null,
          ),
          child: Row(
            children: [
              Icon(e.icon, color: scheme.primary, size: 22),
              const SizedBox(width: 12),
              Text(
                e.label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              if (selected) Icon(Icons.check_circle, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }

  /// Live preview of the daily targets the edited profile produces.
  Widget _targetsPreview(BuildContext context) {
    final p = _edited;
    final scheme = Theme.of(context).colorScheme;
    Widget metric(String value, String label) => Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.nutrition,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.nutrition.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            'Your daily targets with these settings',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          Gap.s,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              metric('${p.dailyCalorieTarget}', 'kcal'),
              metric('${p.proteinTargetG}g', 'protein'),
              metric(
                '${(p.waterTargetMl / 1000).toStringAsFixed(1)}L',
                'water',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
