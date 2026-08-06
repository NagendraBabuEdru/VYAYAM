import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/recipe_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/chirp_bird.dart';

/// Calorie Guess — a dish appears, slide to guess its calories, Chirp tells you
/// how close you were. Pure learning, all-ages, reuses the recipe library.
class CalorieGuessGame extends StatefulWidget {
  const CalorieGuessGame({super.key});

  @override
  State<CalorieGuessGame> createState() => _CalorieGuessGameState();
}

class _CalorieGuessGameState extends State<CalorieGuessGame> {
  static const _bestKey = 'calorie_guess';
  static const totalRounds = 5;
  final _rng = math.Random();
  late Recipe _dish;
  double _guess = 300;
  bool _revealed = false;
  bool _finished = false; // all rounds played → results screen
  int _round = 1;
  int _streak = 0; // consecutive close-enough guesses this session
  int _earned = 0; // stars earned this game

  @override
  void initState() {
    super.initState();
    _dish = RecipeData.all[_rng.nextInt(RecipeData.all.length)];
  }

  void _reveal() {
    final diff = (_guess.round() - _dish.kcal).abs();
    int stars;
    if (diff <= 25) {
      stars = 3;
    } else if (diff <= 60) {
      stars = 2;
    } else if (diff <= 120) {
      stars = 1;
    } else {
      stars = 0;
    }
    setState(() {
      _revealed = true;
      _earned += stars;
      if (diff <= 60) {
        _streak++;
      } else {
        _streak = 0;
      }
    });
    if (stars > 0) context.read<AppState>().addStars(stars);
    context.read<AppState>().recordGameBest(_bestKey, _streak);
  }

  void _next() {
    if (_round >= totalRounds) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _round++;
      Recipe pick;
      do {
        pick = RecipeData.all[_rng.nextInt(RecipeData.all.length)];
      } while (pick.name == _dish.name && RecipeData.all.length > 1);
      _dish = pick;
      _guess = 300;
      _revealed = false;
    });
  }

  void _playAgain() {
    setState(() {
      _finished = false;
      _revealed = false;
      _round = 1;
      _streak = 0;
      _earned = 0;
      _guess = 300;
      _dish = RecipeData.all[_rng.nextInt(RecipeData.all.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    final diff = (_guess.round() - _dish.kcal).abs();
    final best = context.watch<AppState>().gameBest(_bestKey);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calorie Guess'),
        actions: [
          Center(
            child: Text('⭐ $_earned', style: const TextStyle(fontSize: 16)),
          ),
          Gap.m,
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: _finished
            ? _resultsView(best)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _scoreRow(best),
                  Gap.l,
                  // The dish card.
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 28),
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
                        Text(_dish.emoji, style: const TextStyle(fontSize: 68)),
                        Gap.s,
                        Text(
                          _dish.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${_dish.meal.label} • ${_dish.veg ? "Veg" : "Non-veg"}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  Gap.l,
                  if (!_revealed) ...[
                    Text(
                      'Your guess',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    Text(
                      '${_guess.round()} kcal',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Slider(
                      value: _guess,
                      min: 50,
                      max: 600,
                      divisions: 55,
                      label: '${_guess.round()}',
                      onChanged: (v) => setState(() => _guess = v),
                    ),
                    Gap.s,
                    FilledButton(
                      onPressed: _reveal,
                      child: const Text('Reveal'),
                    ),
                  ] else ...[
                    _resultCard(diff),
                    Gap.m,
                    FilledButton(
                      onPressed: _next,
                      child: Text(
                        _round >= totalRounds
                            ? 'See results 🏁'
                            : 'Next dish →',
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _scoreRow(int best) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      _pill('🍽 Round', '$_round of $totalRounds'),
      _pill('🔥 Streak', '$_streak'),
      _pill('🏆 Best streak', '$best'),
    ],
  );

  /// End-of-game summary: how the 5 rounds went, with a replay.
  Widget _resultsView(int best) {
    final maxStars = totalRounds * 3;
    final (title, sub) = switch (_earned) {
      >= 12 => ('Calorie master! 🏆', 'Your food radar is seriously sharp.'),
      >= 7 => ('Great food sense! 🌟', 'Most dishes barely fooled you.'),
      >= 3 => ('Getting there! 💪', 'A few surprises — that\'s how we learn.'),
      _ => ('Every guess taught you something 💡', 'Play again — it sticks!'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Gap.l,
        const Center(child: ChirpBird(size: 84)),
        Gap.m,
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        Gap.xs,
        Text(
          sub,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Gap.l,
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.nutrition.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppTheme.nutrition.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _pill('⭐ Stars earned', '$_earned / $maxStars'),
              _pill('🔥 Final streak', '$_streak'),
              _pill('🏆 Best streak', '$best'),
            ],
          ),
        ),
        Gap.l,
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTheme.nutrition),
          onPressed: _playAgain,
          child: const Text('Play again'),
        ),
        Gap.s,
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back to games'),
        ),
      ],
    );
  }

  Widget _pill(String label, String value) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
      ),
    ],
  );

  Widget _resultCard(int diff) {
    final (msg, color) = switch (diff) {
      <= 25 => ('Spot on! 🎯', AppTheme.nutrition),
      <= 60 => ('So close! 👏', AppTheme.nutrition),
      <= 120 => ('Not bad 🙂', AppTheme.rhythm),
      _ => ('Now you know 💡', AppTheme.exercise),
    };
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ChirpBird(size: 44),
              Gap.s,
              Text(
                msg,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          Gap.m,
          Text(
            'Actual: ${_dish.kcal} kcal',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          Text(
            'You were off by $diff kcal',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Gap.s,
          Text(
            '${_dish.proteinG} g protein • ${_dish.minutes} min to cook',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
