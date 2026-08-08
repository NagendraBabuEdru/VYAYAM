// Widget flow tests: first launch, onboarding → home, pillar navigation,
// and recipe search.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vyayam/app.dart';
import 'package:vyayam/models/profile.dart';
import 'package:vyayam/providers/app_state.dart';
import 'package:vyayam/providers/step_tracker.dart';
import 'package:vyayam/screens/nutrition/recipes_screen.dart';
import 'package:vyayam/services/storage_service.dart';
import 'package:vyayam/services/notification_service.dart';

Profile _profile() => Profile(
  name: 'Ravi',
  ageGroup: AgeGroup.youthAdult,
  gender: Gender.male,
  goal: FitnessGoal.stayFit,
  activity: ActivityLevel.light,
  age: 28,
  heightCm: 172,
  weightKg: 70,
);

Future<Widget> _app({
  Widget? home,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final storage = await StorageService.init();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => AppState(storage, NotificationService()),
      ),
      ChangeNotifierProvider(create: (_) => StepTracker(storage)),
    ],
    child: home == null ? const VyayamApp() : MaterialApp(home: home),
  );
}

/// The home shell hosts Chirp, whose idle animation loops forever — so
/// `pumpAndSettle` would time out. Pump a bounded set of frames instead: enough
/// for async profile saves, rebuilds and tab/route transitions to complete.
Future<void> _pumpHome(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('first launch shows onboarding welcome', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Vyayam 🧘'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('completing onboarding lands on the home dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    // 4 × Continue through welcome/body/goal/activity, then finish.
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Start my journey'), findsOneWidget);
    await tester.tap(find.text('Start my journey'));
    await _pumpHome(tester);

    // Lands on the Home dashboard.
    expect(find.text('Hi Friend 👋'), findsOneWidget); // default name
    expect(find.text('Jump in'), findsOneWidget);
  });

  testWidgets('existing profile skips onboarding and tabs navigate pillars', (
    tester,
  ) async {
    await tester.pumpWidget(
      await _app(prefs: {'profile_json': _profile().toJson()}),
    );
    await _pumpHome(tester);

    // Straight to the Home dashboard.
    expect(find.text('Hi Ravi 👋'), findsOneWidget);
    expect(find.text('Jump in'), findsOneWidget);

    // Rhythm pillar sits second — health leads.
    await tester.tap(find.byIcon(Icons.schedule_outlined));
    await _pumpHome(tester);
    expect(find.text('Daily Rhythm'), findsOneWidget);
    expect(find.text('Water breaks'), findsOneWidget);
    expect(find.text('Medicine reminders'), findsOneWidget);

    // Nutrition pillar.
    await tester.tap(find.byIcon(Icons.restaurant_outlined));
    await _pumpHome(tester);
    expect(find.text("Today's energy"), findsOneWidget);
    expect(find.text('Healthy recipes'), findsOneWidget);

    // Move & Mind combines Exercise and Yoga behind one tab.
    await tester.tap(find.byIcon(Icons.fitness_center_outlined));
    await _pumpHome(tester);
    expect(find.text('Move today'), findsOneWidget);
    await tester.tap(find.text('Mind & Yoga'));
    await _pumpHome(tester);
    expect(find.text('Breathing techniques'), findsOneWidget);
    expect(find.text('Box breathing'), findsOneWidget);
  });

  testWidgets('recipe search filters by name and ingredient', (tester) async {
    await tester.pumpWidget(
      await _app(
        home: const RecipesScreen(),
        prefs: {'profile_json': _profile().toJson()},
      ),
    );
    await tester.pumpAndSettle();

    // Everything visible initially (first items at least).
    expect(find.text('Masala oats'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'paneer');
    await tester.pumpAndSettle();

    expect(find.text('Paneer bhurji + roti'), findsOneWidget);
    expect(find.text('Masala oats'), findsNothing);
  });

  testWidgets('mood check-in card records and disappears', (tester) async {
    // Use a tall surface so the mood card (near the top) and Chirp (pinned to
    // the bottom-right corner) don't overlap.
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      await _app(prefs: {'profile_json': _profile().toJson()}),
    );
    await _pumpHome(tester);

    expect(find.text('How’s your energy today?'), findsOneWidget);
    await tester.tap(find.text('⚡'));
    await _pumpHome(tester);
    expect(find.text('How’s your energy today?'), findsNothing);
  });
}
