import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../games/games_hub.dart';
import '../move/move_mind_screen.dart';
import '../nutrition/nutrition_screen.dart';
import '../rhythm/rhythm_screen.dart';
import 'home_screen.dart';

/// Health-first navigation: the care pillars lead (Rhythm with its medicine
/// reminders, then Nutrition), and Exercise + Mind & Yoga share one
/// "Move & Mind" tab. Age/gender personalisation happens *inside* each
/// pillar, not here.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onNavigate: _go),
      const RhythmScreen(),
      const NutritionScreen(),
      const MoveMindScreen(),
    ];
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: _index, children: pages),
          FloatingChirp(onNavigate: _go),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Rhythm',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant),
            label: 'Nutrition',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: 'Move & Mind',
          ),
        ],
      ),
    );
  }
}

/// Reusable pillar header shown at the top of each pillar screen.
class PillarHeader extends StatelessWidget {
  final String greeting;
  final String title;
  final Color accent;
  final Widget? trailing;
  const PillarHeader({
    super.key,
    required this.greeting,
    required this.title,
    required this.accent,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
                Gap.xs,
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
