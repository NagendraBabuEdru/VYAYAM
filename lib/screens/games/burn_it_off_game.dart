import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/chirp_bird.dart';

/// One tempting treat and roughly what it "costs" in movement.
class _Treat {
  final String name;
  final String emoji;
  final int kcal;
  const _Treat(this.name, this.emoji, this.kcal);
}

/// Burn It Off — tap a treat, see what it costs in movement. Reuses the same
/// MET math as the calorie loop, personalised to the user's weight. The tone is
/// playful and guilt-free: move a little, enjoy your food.
class BurnItOffGame extends StatefulWidget {
  const BurnItOffGame({super.key});

  @override
  State<BurnItOffGame> createState() => _BurnItOffGameState();
}

class _BurnItOffGameState extends State<BurnItOffGame> {
  static const _treats = [
    _Treat('Samosa', '🥟', 260),
    _Treat('Gulab jamun (2)', '🍮', 300),
    _Treat('Masala dosa', '🥞', 350),
    _Treat('Jalebi', '🍥', 150),
    _Treat('Vada pav', '🍔', 290),
    _Treat('Chocolate bar', '🍫', 250),
    _Treat('Potato chips', '🥔', 280),
    _Treat('Cola (can)', '🥤', 140),
    _Treat('Ice cream', '🍨', 210),
    _Treat('Biryani plate', '🍛', 480),
  ];

  _Treat? _selected;
  final Set<String> _explored = {};
  bool _bonusGiven = false; // completion bonus awarded once per session

  bool get _allExplored => _explored.length == _treats.length;

  double get _weight => context.read<AppState>().profile?.weightKg ?? 65;

  /// Minutes of an activity (given its MET) to burn [kcal] at the user's weight.
  int _minutes(int kcal, double met) {
    final perMin = met * _weight / 60.0;
    return (kcal / perMin).round().clamp(1, 999);
  }

  int _steps(int kcal) => (kcal / (0.0005 * _weight)).round();

  void _pick(_Treat t) {
    setState(() => _selected = t);
    if (_explored.add(t.name)) {
      context.read<AppState>().addStars(1); // curiosity reward
    }
    if (_allExplored && !_bonusGiven) {
      _bonusGiven = true;
      context.read<AppState>().addStars(5); // finished the whole menu!
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Burn It Off'),
        actions: [
          Center(
            child: Text(
              '⭐ ${_explored.length}',
              style: const TextStyle(fontSize: 16),
            ),
          ),
          Gap.m,
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tap a treat to see what it costs in movement 🙂',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Gap.m,
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [for (final t in _treats) _treatChip(t)],
            ),
            Gap.l,
            if (_selected != null) _costCard(_selected!),
            if (_allExplored) ...[Gap.l, _completionBanner()],
          ],
        ),
      ),
    );
  }

  /// The game's ending: every treat explored → celebrate and wrap up.
  Widget _completionBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.nutrition.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.nutrition.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const ChirpBird(size: 46),
          Gap.m,
          const Expanded(
            child: Text(
              'Menu complete! 🎉 You explored all 10 treats '
              '(+5 bonus stars). Remember: food is fuel, movement is the '
              'thank-you note.',
              style: TextStyle(fontWeight: FontWeight.w700, height: 1.3),
            ),
          ),
          Gap.s,
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.nutrition),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _treatChip(_Treat t) {
    final on = _selected?.name == t.name;
    return GestureDetector(
      onTap: () => _pick(t),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: on
              ? AppTheme.exercise.withValues(alpha: 0.14)
              : Theme.of(context).colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: on
                ? AppTheme.exercise
                : Theme.of(
                    context,
                  ).colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.emoji, style: const TextStyle(fontSize: 20)),
            Gap.s,
            Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _costCard(_Treat t) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.stageTop, AppTheme.stageBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Text(
            '${t.emoji}  ${t.name}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '${t.kcal} kcal',
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
          Gap.l,
          const Text(
            'To burn it off, roughly:',
            style: TextStyle(color: Colors.white70),
          ),
          Gap.m,
          _row('🚶', 'Brisk marching', '${_minutes(t.kcal, 5.0)} min'),
          _row('🏋️', 'Bodyweight squats', '${_minutes(t.kcal, 5.5)} min'),
          _row('🤸', 'Jumping jacks', '${_minutes(t.kcal, 7.5)} min'),
          _row('👣', 'Or about', '${_steps(t.kcal)} steps'),
          Gap.l,
          Row(
            children: [
              const ChirpBird(size: 40),
              Gap.s,
              const Expanded(
                child: Text(
                  'Totally worth it — just move a little and enjoy it '
                  'guilt-free! 💛',
                  style: TextStyle(color: Colors.white, height: 1.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        Gap.m,
        Expanded(
          child: Text(label, style: const TextStyle(color: Colors.white70)),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
