import '../models/profile.dart';

class Meal {
  final String name;
  final String time;
  final int approxCalories;
  final String veg; // vegetarian suggestion
  final String nonVeg; // non-vegetarian suggestion
  const Meal({
    required this.name,
    required this.time,
    required this.approxCalories,
    required this.veg,
    required this.nonVeg,
  });
}

/// Simple guideline-based meal plan. Portions scale loosely with the user's
/// calorie target. These are general suggestions, not a prescribed diet.
class NutritionData {
  NutritionData._();

  static List<Meal> planFor(Profile p) {
    final t = p.dailyCalorieTarget;
    return [
      Meal(
        name: 'Breakfast',
        time: '8:00 AM',
        approxCalories: (t * 0.25).round(),
        veg: 'Oats with banana & nuts, or veg poha',
        nonVeg: 'Egg omelette with 2 slices of toast',
      ),
      Meal(
        name: 'Mid-morning snack',
        time: '11:00 AM',
        approxCalories: (t * 0.10).round(),
        veg: 'A fruit + handful of almonds',
        nonVeg: 'Greek yogurt with berries',
      ),
      Meal(
        name: 'Lunch',
        time: '1:30 PM',
        approxCalories: (t * 0.30).round(),
        veg: 'Dal, 2 rotis, sabzi, salad, curd',
        nonVeg: 'Grilled chicken, rice, dal, salad',
      ),
      Meal(
        name: 'Evening snack',
        time: '5:00 PM',
        approxCalories: (t * 0.10).round(),
        veg: 'Sprouts chaat or roasted chana',
        nonVeg: 'Boiled eggs or a protein shake',
      ),
      Meal(
        name: 'Dinner',
        time: '8:00 PM',
        approxCalories: (t * 0.25).round(),
        veg: 'Paneer / tofu with veggies & 1–2 rotis',
        nonVeg: 'Grilled fish or chicken with veggies',
      ),
    ];
  }

  /// Short, friendly nutrition tips tailored a little to the goal.
  static List<String> tipsFor(FitnessGoal goal) {
    final common = [
      'Eat slowly and stop at about 80% full.',
      'Fill half your plate with vegetables.',
      'Cut sugary drinks — water, buttermilk or green tea instead.',
    ];
    switch (goal) {
      case FitnessGoal.loseFat:
        return [
          'Keep a mild calorie deficit — slow loss is lasting loss.',
          'Prioritise protein to stay full and hold muscle.',
          ...common,
        ];
      case FitnessGoal.buildMuscle:
        return [
          'Eat in a small surplus and hit your protein target daily.',
          'Have some protein within an hour after training.',
          ...common,
        ];
      case FitnessGoal.stayFit:
        return [
          'Aim for balanced plates and consistent meal timings.',
          ...common,
        ];
    }
  }
}
