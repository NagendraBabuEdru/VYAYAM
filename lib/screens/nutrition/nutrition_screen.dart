import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/nutrition_data.dart';
import '../../models/food_entry.dart';
import '../../models/profile.dart';
import '../../providers/app_state.dart';
import '../../providers/step_tracker.dart';
import '../../theme/app_theme.dart';
import '../home/home_shell.dart';
import 'recipes_screen.dart';

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  bool _veg = true;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AppState>().profile;
    if (profile == null) return const SizedBox.shrink();

    final meals = NutritionData.planFor(profile);
    final tips = NutritionData.tipsFor(profile.goal);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const PillarHeader(
            greeting: 'Fuel your day',
            title: 'Nutrition',
            accent: AppTheme.nutrition,
          ),
          Gap.s,
          _targetsCard(
            context,
            profile.dailyCalorieTarget,
            profile.proteinTargetG,
            profile.waterTargetMl,
          ),
          Gap.m,
          _energyTodayCard(context, profile),
          _mealsTodaySection(context),
          Gap.m,
          _recipesCard(context),
          Gap.l,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Text(
                  'Meal plan',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Veg')),
                    ButtonSegment(value: false, label: Text('Non-veg')),
                  ],
                  selected: {_veg},
                  onSelectionChanged: (s) => setState(() => _veg = s.first),
                ),
              ],
            ),
          ),
          Gap.s,
          ...meals.map((m) => _mealTile(context, m)),
          Gap.l,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Tips for ${profile.goal.label.toLowerCase()}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Gap.s,
          ...tips.map(
            (t) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: AppTheme.nutrition,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t)),
                ],
              ),
            ),
          ),
          Gap.m,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Calorie and protein targets are general estimates (Mifflin-St Jeor). '
              'For a medical or specialised diet, consult a nutritionist.',
              style: TextStyle(
                fontSize: 11.5,
                color: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Today's energy balance: base target + earned from activity − eaten
  /// (if the user chooses to log food) = remaining.
  Widget _energyTodayCard(BuildContext context, Profile profile) {
    final state = context.watch<AppState>();
    final steps = context.watch<StepTracker>();
    final now = DateTime.now();

    final workoutKcal = state.workoutCaloriesToday(now);
    final stepKcal = StepTracker.stepCalories(
      profile.weightKg,
      steps.todaySteps,
    );
    final earned = workoutKcal + stepKcal;
    final budget = profile.dailyCalorieTarget + earned;
    final eaten = state.eatenToday(now);
    final remaining = budget - eaten.kcal;
    final logging = eaten.kcal > 0;
    final scheme = Theme.of(context).colorScheme;

    Widget metric(String value, String label, Color color) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppTheme.exercise,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  "Today's energy",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Log food'),
                  onPressed: () => _openQuickAdd(context),
                ),
              ],
            ),
            Gap.s,
            Row(
              children: [
                metric('$budget', 'budget', AppTheme.nutrition),
                metric('+$earned', 'earned', AppTheme.exercise),
                metric('${eaten.kcal}', 'eaten', scheme.onSurface),
                metric(
                  '$remaining',
                  'remaining',
                  remaining >= 0 ? AppTheme.nutrition : AppTheme.exercise,
                ),
              ],
            ),
            Gap.s,
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: budget == 0 ? 0 : (eaten.kcal / budget).clamp(0.0, 1.0),
                minHeight: 9,
                color: remaining >= 0 ? AppTheme.nutrition : AppTheme.exercise,
                backgroundColor: AppTheme.nutrition.withValues(alpha: 0.12),
              ),
            ),
            Gap.xs,
            Text(
              !logging
                  ? (earned == 0
                        ? 'Move today — workouts and steps raise your budget. '
                              'Log food to count calories (optional).'
                        : '+$earned earned from '
                              '${workoutKcal > 0 ? 'workouts' : ''}'
                              '${workoutKcal > 0 && stepKcal > 0 ? ' + ' : ''}'
                              '${stepKcal > 0 ? 'steps' : ''}. '
                              'Log food to count calories (optional).')
                  : remaining >= 0
                  ? '$remaining kcal left today • ${eaten.protein}g protein eaten'
                  : 'A little over today — tomorrow is a fresh start 🙂',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  /// Quick-add sheet for anything not in the recipe list (home food etc.).
  void _openQuickAdd(BuildContext context) {
    final nameCtrl = TextEditingController();
    final kcalCtrl = TextEditingController();
    final proteinCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Log food',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Gap.m,
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What did you eat?',
                border: OutlineInputBorder(),
              ),
            ),
            Gap.s,
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: kcalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Calories (kcal)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: proteinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Protein g (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            Gap.l,
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.nutrition,
              ),
              onPressed: () {
                final kcal = int.tryParse(kcalCtrl.text.trim());
                if (kcal == null || kcal <= 0 || kcal > 5000) return;
                final protein = (int.tryParse(proteinCtrl.text.trim()) ?? 0)
                    .clamp(0, 500);
                final name = nameCtrl.text.trim();
                context.read<AppState>().addFood(
                  FoodEntry(
                    id: DateTime.now().millisecondsSinceEpoch,
                    name: name.isEmpty ? 'Food' : name,
                    kcal: kcal,
                    proteinG: protein,
                    date: DateTime.now(),
                  ),
                );
                Navigator.of(sheetCtx).pop();
              },
              child: const Text('Add to today'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      // The sheet's exit animation still runs after the future completes —
      // disposing immediately crashes the closing TextFields.
      Future.delayed(const Duration(seconds: 1), () {
        nameCtrl.dispose();
        kcalCtrl.dispose();
        proteinCtrl.dispose();
      });
    });
  }

  /// Compact list of what's been logged today, with remove.
  Widget _mealsTodaySection(BuildContext context) {
    final state = context.watch<AppState>();
    final today = state.foodToday(DateTime.now());
    if (today.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's meals",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Gap.s,
          ...today.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.restaurant_rounded,
                    size: 17,
                    color: AppTheme.nutrition,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      e.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${e.kcal} kcal',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 17),
                    onPressed: () => context.read<AppState>().removeFood(e.id),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Entry into the recipes module — "thinking about food? ask us."
  Widget _recipesCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const RecipesScreen())),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.nutrition,
                AppTheme.nutrition.withValues(alpha: 0.75),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Text('🍲', style: TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Healthy recipes',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Wondering what to cook? Picks that fit your goal & calories.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Widget _targetsCard(
    BuildContext context,
    int calories,
    int protein,
    int waterMl,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.nutrition.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _metric(context, '$calories', 'kcal / day'),
            _divider(),
            _metric(context, '${protein}g', 'protein'),
            _divider(),
            _metric(
              context,
              '${(waterMl / 1000).toStringAsFixed(1)}L',
              'water',
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    height: 34,
    color: Colors.black.withValues(alpha: 0.08),
  );

  Widget _metric(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.nutrition,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _mealTile(BuildContext context, Meal m) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Column(
                children: [
                  Text(
                    m.time.split(' ').first,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    m.time.split(' ').last,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Container(
                width: 1,
                height: 40,
                color: Colors.black.withValues(alpha: 0.06),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Gap.xs,
                    Text(
                      _veg ? m.veg : m.nonVeg,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${m.approxCalories}\nkcal',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.nutrition,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
