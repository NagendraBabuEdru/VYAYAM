import 'package:flutter/material.dart';
import '../../data/breath_techniques.dart';
import '../../data/routine_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/routine_card.dart';
import '../home/home_shell.dart';
import 'breathing_screen.dart';

class YogaScreen extends StatelessWidget {
  const YogaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const PillarHeader(
            greeting: 'Breathe and unwind',
            title: 'Mind & Yoga',
            accent: AppTheme.yoga,
          ),
          Gap.s,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.yoga.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.spa_rounded, color: AppTheme.yoga, size: 32),
                  Gap.m,
                  Expanded(
                    child: Text(
                      'Voice-guided flows to start or end your day calm. '
                      'Close your eyes — I’ll lead the way.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Gap.m,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Breathing techniques',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 2, 20, 8),
            child: Text(
              'Pick what fits the moment — each is about a minute.',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
          ...BreathTechniques.all.map((t) => _BreathTile(technique: t)),
          Gap.l,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Flows',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Gap.s,
          ...RoutineData.yogaFlows.map(
            (r) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: RoutineCard(routine: r, accent: AppTheme.yoga),
            ),
          ),
        ],
      ),
    );
  }
}

/// A single breathing technique row → launches its guided session.
class _BreathTile extends StatelessWidget {
  final BreathTechnique technique;
  const _BreathTile({required this.technique});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BreathingScreen(technique: technique),
          ),
        ),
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
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.yoga.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  technique.emoji,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      technique.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      technique.benefit,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Gap.xs,
                    Text(
                      technique.pattern,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.yoga,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.play_circle_fill_rounded,
                color: AppTheme.yoga,
                size: 32,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
