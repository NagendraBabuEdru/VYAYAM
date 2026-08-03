import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/chirp_bird.dart';

/// A food tile: its emoji plus the real protein/fibre a match of one contributes.
class _Food {
  final String name;
  final String emoji;
  final int protein; // grams per tile
  final int fiber; // grams per tile
  final Color bg;
  const _Food(this.name, this.emoji, this.protein, this.fiber, this.bg);
}

const _vegPlate = <_Food>[
  _Food('Dal', '🫘', 3, 2, Color(0xFFF3E2C7)),
  _Food('Paneer', '🧀', 5, 0, Color(0xFFFDEBD0)),
  _Food('Broccoli', '🥦', 1, 3, Color(0xFFD5EFD6)),
  _Food('Spinach', '🥬', 1, 2, Color(0xFFCDE8CF)),
  _Food('Carrot', '🥕', 0, 2, Color(0xFFFAD9C0)),
  _Food('Tomato', '🍅', 0, 1, Color(0xFFF8CFCB)),
];

const _nonVegPlate = <_Food>[
  _Food('Egg', '🥚', 6, 0, Color(0xFFFBEED3)),
  _Food('Chicken', '🍗', 8, 0, Color(0xFFF3D9C2)),
  _Food('Fish', '🐟', 7, 0, Color(0xFFD3E7F2)),
  _Food('Paneer', '🧀', 5, 0, Color(0xFFFDEBD0)),
  _Food('Broccoli', '🥦', 1, 3, Color(0xFFD5EFD6)),
  _Food('Spinach', '🥬', 1, 2, Color(0xFFCDE8CF)),
];

/// Nutri Match — a match-3 where clearing food adds its real protein & fibre.
/// Hit both the protein and fibre goals before the moves run out to build a
/// balanced plate.
class NutriMatchGame extends StatefulWidget {
  const NutriMatchGame({super.key});

  @override
  State<NutriMatchGame> createState() => _NutriMatchGameState();
}

class _NutriMatchGameState extends State<NutriMatchGame> {
  static const rows = 8, cols = 6, startMoves = 18;
  static const _bestKey = 'nutri_match';

  // Goals mirror reality: veg plates reach fibre easily but protein is harder;
  // non-veg plates are protein-rich but you must hunt greens for fibre.
  int get proteinGoal => _veg ? 55 : 90;
  int get fiberGoal => _veg ? 40 : 25;

  final _rng = math.Random();
  late List<List<int>> _grid; // tile index into _plate, or -1 = empty
  List<_Food> _plate = _vegPlate;
  bool _veg = true;

  int _selR = -1, _selC = -1;
  int _protein = 0, _fiber = 0, _moves = startMoves;
  bool _busy = false;
  String _gain = '';
  int _status = 0; // 0 playing, 1 won, -1 out of moves
  int _round = 0; // bumped on new game so stale cascade loops bail out

  @override
  void initState() {
    super.initState();
    _newGame(_veg);
  }

  void _newGame(bool veg) {
    _round++;
    _busy = false;
    _veg = veg;
    _plate = veg ? _vegPlate : _nonVegPlate;
    _protein = 0;
    _fiber = 0;
    _moves = startMoves;
    _selR = _selC = -1;
    _gain = '';
    _status = 0;
    // Build imperatively so each tile can see already-placed neighbours and
    // avoid starting the board with ready-made 3-runs.
    final g = <List<int>>[];
    for (var r = 0; r < rows; r++) {
      final row = <int>[];
      for (var c = 0; c < cols; c++) {
        int t;
        do {
          t = _rng.nextInt(_plate.length);
        } while ((c >= 2 && row[c - 1] == t && row[c - 2] == t) ||
            (r >= 2 && g[r - 1][c] == t && g[r - 2][c] == t));
        row.add(t);
      }
      g.add(row);
    }
    _grid = g;
    setState(() {});
  }

  bool _adjacent(int r1, int c1, int r2, int c2) =>
      (r1 == r2 && (c1 - c2).abs() == 1) || (c1 == c2 && (r1 - r2).abs() == 1);

  Future<void> _onTap(int r, int c) async {
    if (_busy || _status != 0) return;
    if (_selR == -1) {
      setState(() {
        _selR = r;
        _selC = c;
      });
      return;
    }
    if (_selR == r && _selC == c) {
      setState(() => _selR = _selC = -1);
      return;
    }
    if (!_adjacent(_selR, _selC, r, c)) {
      setState(() {
        _selR = r;
        _selC = c;
      });
      return;
    }
    final round = _round;
    await _trySwap(_selR, _selC, r, c);
    if (!mounted || round != _round) return;
    setState(() => _selR = _selC = -1);
  }

  Future<void> _trySwap(int r1, int c1, int r2, int c2) async {
    final round = _round;
    _swap(r1, c1, r2, c2);
    if (_findMatches().isEmpty) {
      _swap(r1, c1, r2, c2); // no match → revert
      setState(() {});
      return;
    }
    setState(() => _moves--);
    await _resolve();
    if (!mounted || round != _round) return;
    _checkEnd();
  }

  void _swap(int r1, int c1, int r2, int c2) {
    final tmp = _grid[r1][c1];
    _grid[r1][c1] = _grid[r2][c2];
    _grid[r2][c2] = tmp;
  }

  /// Returns all cells that are part of a 3+ run (encoded r*cols+c).
  Set<int> _findMatches() {
    final m = <int>{};
    for (var r = 0; r < rows; r++) {
      var run = 1;
      for (var c = 1; c < cols; c++) {
        if (_grid[r][c] != -1 && _grid[r][c] == _grid[r][c - 1]) {
          run++;
        } else {
          if (run >= 3) {
            for (var k = 0; k < run; k++) {
              m.add(r * cols + (c - 1 - k));
            }
          }
          run = 1;
        }
      }
      if (run >= 3) {
        for (var k = 0; k < run; k++) {
          m.add(r * cols + (cols - 1 - k));
        }
      }
    }
    for (var c = 0; c < cols; c++) {
      var run = 1;
      for (var r = 1; r < rows; r++) {
        if (_grid[r][c] != -1 && _grid[r][c] == _grid[r - 1][c]) {
          run++;
        } else {
          if (run >= 3) {
            for (var k = 0; k < run; k++) {
              m.add((r - 1 - k) * cols + c);
            }
          }
          run = 1;
        }
      }
      if (run >= 3) {
        for (var k = 0; k < run; k++) {
          m.add((rows - 1 - k) * cols + c);
        }
      }
    }
    return m;
  }

  /// Clears matches, tallies nutrition, drops & refills, and cascades.
  Future<void> _resolve() async {
    final round = _round;
    _busy = true;
    while (true) {
      final matches = _findMatches();
      if (matches.isEmpty) break;
      var gp = 0, gf = 0;
      for (final cell in matches) {
        final food = _plate[_grid[cell ~/ cols][cell % cols]];
        gp += food.protein;
        gf += food.fiber;
        _grid[cell ~/ cols][cell % cols] = -1;
      }
      _protein += gp;
      _fiber += gf;
      _gain = _gainText(gp, gf);
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 200));
      // The screen may have been closed or the board reset mid-cascade.
      if (!mounted || round != _round) return;
      _collapse();
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 160));
      if (!mounted || round != _round) return;
    }
    _gain = '';
    _busy = false;
    setState(() {});
  }

  String _gainText(int p, int f) {
    final parts = <String>[];
    if (p > 0) parts.add('+${p}g protein');
    if (f > 0) parts.add('+${f}g fibre');
    return parts.join('  •  ');
  }

  /// Gravity: existing tiles fall, new ones drop in from the top.
  void _collapse() {
    for (var c = 0; c < cols; c++) {
      final column = <int>[];
      for (var r = rows - 1; r >= 0; r--) {
        if (_grid[r][c] != -1) column.add(_grid[r][c]);
      }
      for (var r = rows - 1; r >= 0; r--) {
        final idx = rows - 1 - r;
        _grid[r][c] = idx < column.length
            ? column[idx]
            : _rng.nextInt(_plate.length);
      }
    }
  }

  void _checkEnd() {
    if (_protein >= proteinGoal && _fiber >= fiberGoal) {
      _status = 1;
      context.read<AppState>().addStars(3);
    } else if (_moves <= 0) {
      _status = -1;
      context.read<AppState>().addStars(1); // friendly participation reward
    }
    context.read<AppState>().recordGameBest(_bestKey, _protein + _fiber);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutri Match'),
        actions: [
          IconButton(
            tooltip: 'New game',
            onPressed: () => _newGame(_veg),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _topBar(),
          Expanded(child: _board()),
          SizedBox(
            height: 30,
            child: Center(
              child: Text(
                _gain,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppTheme.nutrition,
                ),
              ),
            ),
          ),
          if (_status != 0) _endBanner(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          // Veg / Non-veg selector.
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('🥦 Veg')),
              ButtonSegment(value: false, label: Text('🍗 Non-veg')),
            ],
            selected: {_veg},
            onSelectionChanged: (s) => _newGame(s.first),
          ),
          Gap.m,
          Row(
            children: [
              Expanded(
                child: _goalBar(
                  'Protein',
                  _protein,
                  proteinGoal,
                  'g',
                  AppTheme.exercise,
                ),
              ),
              Gap.m,
              Expanded(
                child: _goalBar(
                  'Fibre',
                  _fiber,
                  fiberGoal,
                  'g',
                  AppTheme.nutrition,
                ),
              ),
              Gap.m,
              Column(
                children: [
                  Text(
                    '$_moves',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'moves',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _goalBar(String label, int value, int goal, String unit, Color color) {
    final pct = (value / goal).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label  $value/$goal$unit',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 9,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }

  Widget _board() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(
        builder: (context, box) {
          final tile = math.min(box.maxWidth / cols, box.maxHeight / rows);
          return Center(
            child: SizedBox(
              width: tile * cols,
              height: tile * rows,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var r = 0; r < rows; r++)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var c = 0; c < cols; c++) _tile(r, c, tile),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tile(int r, int c, double size) {
    final idx = _grid[r][c];
    final selected = _selR == r && _selC == c;
    final food = idx >= 0 ? _plate[idx] : null;
    return GestureDetector(
      onTap: () => _onTap(r, c),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        child: Container(
          decoration: BoxDecoration(
            color: food?.bg ?? Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: AppTheme.seed, width: 3)
                : Border.all(color: Colors.black.withValues(alpha: 0.05)),
          ),
          alignment: Alignment.center,
          child: Text(
            food?.emoji ?? '',
            style: TextStyle(fontSize: size * 0.5),
          ),
        ),
      ),
    );
  }

  Widget _endBanner() {
    final won = _status == 1;
    final color = won ? AppTheme.nutrition : AppTheme.rhythm;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const ChirpBird(size: 46),
          Gap.m,
          Expanded(
            child: Text(
              won
                  ? 'Balanced plate! ⭐⭐⭐\n${_protein}g protein • ${_fiber}g fibre'
                  : 'Good plate! Chirp\'s happy 💛\nGot ${_protein}g protein • ${_fiber}g fibre',
              style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3),
            ),
          ),
          Gap.s,
          FilledButton(
            onPressed: () => _newGame(_veg),
            child: const Text('Again'),
          ),
        ],
      ),
    );
  }
}
