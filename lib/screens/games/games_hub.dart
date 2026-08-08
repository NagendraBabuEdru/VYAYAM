import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/breath_techniques.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/chirp_bird.dart';
import '../yoga/breathing_screen.dart';
import 'burn_it_off_game.dart';
import 'calorie_guess_game.dart';
import 'nutri_match_game.dart';

/// One entry in Chirp's games hub.
class _Game {
  final String title;
  final String blurb;
  final String emoji;
  final Color color;
  final WidgetBuilder? screen; // null → coming soon
  const _Game(this.title, this.blurb, this.emoji, this.color, this.screen);
}

const _games = <_Game>[
  _Game(
    'Nutri Match',
    'Match food, build a balanced plate',
    '🍳',
    AppTheme.nutrition,
    _openNutriMatch,
  ),
  _Game(
    'Calorie Guess',
    'Guess a dish\'s calories',
    '🍽️',
    AppTheme.rhythm,
    _openCalorieGuess,
  ),
  _Game(
    'Burn It Off',
    'What does that treat cost?',
    '🔥',
    AppTheme.exercise,
    _openBurnItOff,
  ),
  _Game(
    'Hold Challenge',
    'Beat your best plank — soon',
    '⏱️',
    AppTheme.yoga,
    null,
  ),
];

Widget _openNutriMatch(BuildContext _) => const NutriMatchGame();
Widget _openCalorieGuess(BuildContext _) => const CalorieGuessGame();
Widget _openBurnItOff(BuildContext _) => const BurnItOffGame();

/// Slides up Chirp's little games hub.
Future<void> showGamesHub(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final stars = ctx.watch<AppState>().chirpStars;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const ChirpBird(size: 52),
                  Gap.s,
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Play with Chirp',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Quick 1-minute games',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.seed.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '⭐ $stars',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              Gap.l,
              for (final g in _games) ...[_GameCard(g), Gap.s],
            ],
          ),
        ),
      );
    },
  );
}

class _GameCard extends StatelessWidget {
  final _Game game;
  const _GameCard(this.game);

  @override
  Widget build(BuildContext context) {
    final soon = game.screen == null;
    return Opacity(
      opacity: soon ? 0.55 : 1,
      child: Material(
        color: game.color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: soon
              ? null
              : () {
                  Navigator.pop(context); // close the sheet first
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: game.screen!));
                },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: game.color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(game.emoji, style: const TextStyle(fontSize: 24)),
                ),
                Gap.m,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        game.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        game.blurb,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  soon ? Icons.lock_outline : Icons.chevron_right,
                  color: game.color,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A little nudge Chirp offers, plus what tapping it does.
class _Nudge {
  final String text;
  final void Function(BuildContext, ValueChanged<int>?) act;
  const _Nudge(this.text, this.act);
}

void _ngGames(BuildContext c, ValueChanged<int>? nav) => showGamesHub(c);
void _ngCalorie(BuildContext c, ValueChanged<int>? nav) => Navigator.of(
  c,
).push(MaterialPageRoute(builder: (_) => const CalorieGuessGame()));
void _ngMeditate(BuildContext c, ValueChanged<int>? nav) => Navigator.of(
  c,
).push(MaterialPageRoute(builder: (_) => const BreathingScreen()));
void _ngBreath(BuildContext c, ValueChanged<int>? nav) => Navigator.of(c).push(
  MaterialPageRoute(
    builder: (_) => const BreathingScreen(technique: BreathTechniques.coherent),
  ),
);
void _ngMove(BuildContext c, ValueChanged<int>? nav) =>
    nav != null ? nav(3) : showGamesHub(c); // Move & Mind tab
void _ngEat(BuildContext c, ValueChanged<int>? nav) =>
    nav != null ? nav(2) : showGamesHub(c);

/// The rotating things Chirp chirps about — games, movement, food, calm.
const _nudges = <_Nudge>[
  _Nudge('Play a game? 🎮', _ngGames),
  _Nudge('Guess some calories? 🍽️', _ngCalorie),
  _Nudge('Taken your meditation? 🧘', _ngMeditate),
  _Nudge('Free 5 min? Let’s move 🏃', _ngMove),
  _Nudge('Time to eat well 🥗', _ngEat),
  _Nudge('Take a mindful breath 🫁', _ngBreath),
];

/// The corner mascot: Chirp perches on every screen and, every few seconds,
/// flies up with a different friendly nudge (play a game, meditate, move,
/// eat well…). Tap Chirp to do whatever it's currently suggesting. Draggable
/// (chat-head style) and snaps to the nearest edge, so it never blocks content.
class FloatingChirp extends StatefulWidget {
  /// Lets Chirp jump to a pillar tab (Exercise 1, Nutrition 2, …).
  final ValueChanged<int>? onNavigate;
  const FloatingChirp({super.key, this.onNavigate});

  @override
  State<FloatingChirp> createState() => _FloatingChirpState();
}

class _FloatingChirpState extends State<FloatingChirp>
    with SingleTickerProviderStateMixin {
  static const _fpW = 92.0, _fpH = 132.0, _pad = 8.0;

  // Short "hop" animation: Chirp lifts and settles when a new nudge appears.
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  Timer? _timer;
  Offset? _pos; // top-left in the overlay's coordinate space
  int _nudge = 0;
  bool _showBubble = true;

  @override
  void initState() {
    super.initState();
    _hop.forward();
    // Alternate: show a nudge for ~5s, hide for ~5s, then fly in the next one.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() {
        if (_showBubble) {
          _showBubble = false;
        } else {
          _nudge = (_nudge + 1) % _nudges.length;
          _showBubble = true;
          _hop.forward(from: 0);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hop.dispose();
    super.dispose();
  }

  Offset _clamp(Offset p, Size box) => Offset(
    p.dx.clamp(_pad, box.width - _fpW - _pad),
    p.dy.clamp(_pad, box.height - _fpH - _pad),
  );

  void _tap() => _nudges[_nudge].act(context, widget.onNavigate);

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) {
          final area = Size(box.maxWidth, box.maxHeight);
          final pos =
              _pos ??
              Offset(area.width - _fpW - _pad, area.height - _fpH - _pad);
          return Stack(
            children: [
              Positioned(
                left: pos.dx,
                top: pos.dy,
                child: GestureDetector(
                  onTap: _tap,
                  // Track the LIVE position (_pos), not the build-captured
                  // one: several pan events land between frames, and applying
                  // deltas to a stale position drops most of the movement —
                  // Chirp would crawl behind the finger.
                  onPanUpdate: (d) => setState(
                    () => _pos = _clamp((_pos ?? pos) + d.delta, area),
                  ),
                  onPanEnd: (_) {
                    // Snap to whichever side edge is nearer.
                    final at = _pos ?? pos;
                    final onLeft = at.dx + _fpW / 2 < area.width / 2;
                    setState(
                      () => _pos = _clamp(
                        Offset(onLeft ? _pad : area.width - _fpW - _pad, at.dy),
                        area,
                      ),
                    );
                  },
                  child: _chirp(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chirp(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Chirp, your buddy. ${_nudges[_nudge].text}',
      excludeSemantics: true,
      child: _chirpVisual(context),
    );
  }

  Widget _chirpVisual(BuildContext context) {
    return SizedBox(
      width: _fpW,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AnimatedSlide(
            offset: Offset(0, _showBubble ? 0 : 0.3),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            child: AnimatedOpacity(
              opacity: _showBubble ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.energy, // coral to match Chirp
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  _nudges[_nudge].text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
          // The hop: lift on a new nudge, then settle.
          AnimatedBuilder(
            animation: _hop,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -math.sin(_hop.value * math.pi) * 14),
              child: child,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(6),
              child: const ChirpBird(size: 52),
            ),
          ),
        ],
      ),
    );
  }
}
