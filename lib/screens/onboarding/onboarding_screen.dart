import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/profile.dart';
import '../../models/equipment.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

/// A short, friendly onboarding that builds the personalization profile.
/// v1 is tuned to the Youth/Adult mode; other age groups appear as
/// "coming soon" so the all-ages vision is visible from day one.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  final _nameCtrl = TextEditingController();
  Gender _gender = Gender.male;
  FitnessGoal _goal = FitnessGoal.stayFit;
  ActivityLevel _activity = ActivityLevel.light;
  double _age = 25;
  double _height = 170;
  double _weight = 68;
  final Set<Equipment> _equipment = {Equipment.bodyweight};

  @override
  void dispose() {
    _pageController.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final profile = Profile(
      name: _nameCtrl.text.trim().isEmpty ? 'Friend' : _nameCtrl.text.trim(),
      ageGroup: AgeGroup.youthAdult,
      gender: _gender,
      goal: _goal,
      activity: _activity,
      age: _age.round(),
      heightCm: _height,
      weightKg: _weight,
      equipment: _equipment.isEmpty ? {Equipment.bodyweight} : _equipment,
    );
    await context.read<AppState>().saveProfile(profile);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: List.generate(5, (i) {
                  final active = i <= _page;
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: active
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _welcomePage(),
                  _bodyPage(),
                  _goalPage(),
                  _activityPage(),
                  _equipmentPage(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: _next,
                child: Text(_page == 4 ? 'Start my journey' : 'Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepPage({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Gap.m,
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          Gap.s,
          Text(
            subtitle,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 15,
            ),
          ),
          Gap.l,
          child,
        ],
      ),
    );
  }

  Widget _welcomePage() {
    return _stepPage(
      title: 'Welcome to Vyayam 🧘',
      subtitle:
          "Busy life? We'll do the remembering. Let's set you up — it takes a minute.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What should we call you?',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Gap.s,
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Your name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          Gap.l,
          const Text('You are', style: TextStyle(fontWeight: FontWeight.w600)),
          Gap.s,
          Wrap(
            spacing: 8,
            children: Gender.values.map((g) {
              return ChoiceChip(
                label: Text(g.label),
                selected: _gender == g,
                onSelected: (_) => setState(() => _gender = g),
              );
            }).toList(),
          ),
          Gap.l,
          _comingSoonModes(),
        ],
      ),
    );
  }

  Widget _comingSoonModes() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              const Text(
                'More modes coming soon',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Gap.xs,
          Text(
            'Kids • Women’s wellness • Seniors — same app, tuned for them.',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bodyPage() {
    return _stepPage(
      title: 'A little about your body',
      subtitle:
          'We use this only to personalise your targets. It stays on your device.',
      child: Column(
        children: [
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
        ],
      ),
    );
  }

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
        Gap.s,
      ],
    );
  }

  Widget _goalPage() {
    return _stepPage(
      title: "What's your main goal?",
      subtitle:
          'This shapes your workouts and calorie target. You can change it anytime.',
      child: Column(
        children: FitnessGoal.values.map((g) {
          final selected = _goal == g;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _goal = g),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                  color: selected
                      ? Theme.of(
                          context,
                        ).colorScheme.primaryContainer.withValues(alpha: 0.4)
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      _goalIcon(g),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 14),
                    Text(
                      g.label,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (selected)
                      Icon(
                        Icons.check_circle,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _goalIcon(FitnessGoal g) => switch (g) {
    FitnessGoal.loseFat => Icons.local_fire_department_rounded,
    FitnessGoal.buildMuscle => Icons.fitness_center_rounded,
    FitnessGoal.stayFit => Icons.favorite_rounded,
  };

  Widget _activityPage() {
    return _stepPage(
      title: 'How active are you day-to-day?',
      subtitle: 'Be honest — we tune your daily energy needs to this.',
      child: Column(
        children: ActivityLevel.values.map((a) {
          final selected = _activity == a;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ChoiceChip(
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Text(a.label, style: const TextStyle(fontSize: 16)),
              ),
              selected: selected,
              onSelected: (_) => setState(() => _activity = a),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _equipmentPage() {
    return _stepPage(
      title: 'What do you have at home?',
      subtitle:
          'Pick anything you own. Weights unlock more routines and adjust your '
          'calorie burn. You can change this anytime.',
      child: Column(
        children: Equipment.values.map((e) {
          final selected = _equipment.contains(e);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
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
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                  color: selected
                      ? Theme.of(
                          context,
                        ).colorScheme.primaryContainer.withValues(alpha: 0.35)
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(e.icon, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 14),
                    Text(
                      e.label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (selected)
                      Icon(
                        Icons.check_circle,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
