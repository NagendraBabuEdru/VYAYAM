import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/recipe_data.dart';
import '../../models/food_entry.dart';
import '../../models/profile.dart';
import '../../providers/app_state.dart';
import '../../providers/step_tracker.dart';
import '../../theme/app_theme.dart';

/// Healthy recipes, personalized: search anything, filter by meal & veg, and
/// see which picks fit the user's goal and per-meal calorie budget.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  String _query = '';
  MealType? _meal;
  bool _vegOnly = false;

  List<Recipe> _filtered(FitnessGoal? goal) {
    final q = _query.trim().toLowerCase();
    final list = RecipeData.all.where((r) {
      if (_meal != null && r.meal != _meal) return false;
      if (_vegOnly && !r.veg) return false;
      if (q.isNotEmpty &&
          !r.name.toLowerCase().contains(q) &&
          !r.ingredients.any((i) => i.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();
    // Goal-matching recipes first.
    if (goal != null) {
      list.sort(
        (a, b) => (b.goodFor.contains(goal) ? 1 : 0).compareTo(
          a.goodFor.contains(goal) ? 1 : 0,
        ),
      );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final steps = context.watch<StepTracker>();
    final profile = state.profile;
    final goal = profile?.goal;
    final recipes = _filtered(goal);
    final scheme = Theme.of(context).colorScheme;

    // Today's adjusted intake budget: base target + calories earned from
    // workouts and steps today.
    final int? adjustedDaily = profile == null
        ? null
        : profile.dailyCalorieTarget +
              state.workoutCaloriesToday(DateTime.now()) +
              StepTracker.stepCalories(profile.weightKg, steps.todaySteps);

    return Scaffold(
      appBar: AppBar(title: const Text('Healthy recipes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search a dish or ingredient…',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                isDense: true,
              ),
            ),
          ),
          Gap.s,
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: const Text('Veg only'),
                    selected: _vegOnly,
                    selectedColor: AppTheme.nutrition.withValues(alpha: 0.8),
                    labelStyle: TextStyle(
                      color: _vegOnly ? Colors.white : null,
                    ),
                    onSelected: (v) => setState(() => _vegOnly = v),
                  ),
                ),
                ...MealType.values.map(
                  (m) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(m.label),
                      selected: _meal == m,
                      onSelected: (_) =>
                          setState(() => _meal = _meal == m ? null : m),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (goal != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: AppTheme.exercise,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Starred picks fit your goal: ${goal.label.toLowerCase()}'
                      '${adjustedDaily != null ? " • today's budget ~$adjustedDaily kcal" : ''}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Gap.s,
          Expanded(
            child: recipes.isEmpty
                ? Center(
                    child: Text(
                      'No recipes match — try another search.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: recipes.length,
                    itemBuilder: (_, i) => _recipeTile(
                      context,
                      recipes[i],
                      profile,
                      adjustedDaily,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _recipeTile(
    BuildContext context,
    Recipe r,
    Profile? profile,
    int? adjustedDaily,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final starred = profile != null && r.goodFor.contains(profile.goal);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openDetail(context, r, adjustedDaily),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              Text(r.emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _vegMark(r.veg),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            r.name,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (starred)
                          const Icon(
                            Icons.star_rounded,
                            size: 18,
                            color: AppTheme.exercise,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${r.meal.label} • ${r.kcal} kcal • ${r.proteinG}g protein • ${r.minutes} min',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The classic Indian veg/non-veg mark.
  Widget _vegMark(bool veg) {
    final color = veg ? const Color(0xFF1B8A3C) : const Color(0xFFB0442C);
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Center(
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, Recipe r, int? adjustedDaily) {
    // Per-meal budget from today's adjusted total (base + earned activity).
    final budget = adjustedDaily == null
        ? null
        : (adjustedDaily * r.meal.budgetShare).round();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          children: [
            Row(
              children: [
                Text(r.emoji, style: const TextStyle(fontSize: 40)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _vegMark(r.veg),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              r.name,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${r.meal.label} • ${r.minutes} min',
                        style: TextStyle(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Gap.m,
            Row(
              children: [
                _macro(ctx, '${r.kcal}', 'kcal'),
                const SizedBox(width: 10),
                _macro(ctx, '${r.proteinG}g', 'protein'),
                if (budget != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (r.kcal <= budget
                                    ? AppTheme.nutrition
                                    : AppTheme.exercise)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        r.kcal <= budget
                            ? '✓ Fits your ${r.meal.label.toLowerCase()} budget (~$budget kcal)'
                            : 'Above your ${r.meal.label.toLowerCase()} budget (~$budget kcal) — go lighter elsewhere',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Gap.l,
            const Text(
              'Ingredients',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Gap.s,
            ...r.ingredients.map(
              (i) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '•  ',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Expanded(child: Text(i)),
                  ],
                ),
              ),
            ),
            Gap.m,
            const Text(
              'How to make it',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Gap.s,
            ...r.steps.asMap().entries.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: AppTheme.nutrition.withValues(
                        alpha: 0.15,
                      ),
                      child: Text(
                        '${e.key + 1}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.nutrition,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(e.value)),
                  ],
                ),
              ),
            ),
            Gap.m,
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.nutrition,
              ),
              icon: const Icon(Icons.restaurant_rounded),
              label: Text('I ate this — log ${r.kcal} kcal'),
              onPressed: () {
                context.read<AppState>().addFood(
                  FoodEntry(
                    id: DateTime.now().millisecondsSinceEpoch,
                    name: r.name,
                    kcal: r.kcal,
                    proteinG: r.proteinG,
                    date: DateTime.now(),
                  ),
                );
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${r.name} logged — ${r.kcal} kcal ✓'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _macro(BuildContext context, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
