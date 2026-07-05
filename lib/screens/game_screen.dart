import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/puzzle.dart';
import '../painters/board_painter.dart';
import '../services/palette.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../services/audio_manager.dart';

class GameScreen extends StatefulWidget {
  final Puzzle puzzle;
  final AudioManager audio;
  final VoidCallback? onNext;
  const GameScreen({
    super.key,
    required this.puzzle,
    required this.audio,
    this.onNext,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<List<int>> state; // 0 unknown, 1 star, 2 dot
  bool won = false;
  int moves = 0;

  int get _n => widget.puzzle.n;

  @override
  void initState() {
    super.initState();
    state = List.generate(_n, (_) => List.filled(_n, 0));
  }

  void _haptic() {
    if (context.read<SettingsService>().haptics) {
      HapticFeedback.selectionClick();
    }
  }

  void _onTap(int r, int c) {
    if (won) return;
    setState(() {
      state[r][c] = (state[r][c] + 1) % 3;
      moves++;
    });
    final v = state[r][c];
    if (v == 1) {
      widget.audio.place();
    } else if (v == 2) {
      widget.audio.mark();
    } else {
      widget.audio.clear();
    }
    _haptic();
    _checkWin();
  }

  Set<String> _conflicts() {
    final out = <String>{};
    final p = widget.puzzle;
    // adjacency conflicts
    final stars = <List<int>>[];
    for (int r = 0; r < _n; r++) {
      for (int c = 0; c < _n; c++) {
        if (state[r][c] == 1) stars.add([r, c]);
      }
    }
    for (int i = 0; i < stars.length; i++) {
      for (int j = i + 1; j < stars.length; j++) {
        final dr = (stars[i][0] - stars[j][0]).abs();
        final dc = (stars[i][1] - stars[j][1]).abs();
        if (dr <= 1 && dc <= 1) {
          out.add('${stars[i][0]},${stars[i][1]}');
          out.add('${stars[j][0]},${stars[j][1]}');
        }
      }
    }
    // row conflicts
    for (int r = 0; r < _n; r++) {
      final cs = <int>[];
      for (int c = 0; c < _n; c++) {
        if (state[r][c] == 1) cs.add(c);
      }
      if (cs.length > 1) {
        for (final c in cs) {
          out.add('$r,$c');
        }
      }
    }
    // column conflicts
    for (int c = 0; c < _n; c++) {
      final rs = <int>[];
      for (int r = 0; r < _n; r++) {
        if (state[r][c] == 1) rs.add(r);
      }
      if (rs.length > 1) {
        for (final r in rs) {
          out.add('$r,$c');
        }
      }
    }
    // region conflicts
    final regionCells = <int, List<List<int>>>{};
    for (int r = 0; r < _n; r++) {
      for (int c = 0; c < _n; c++) {
        if (state[r][c] == 1) {
          final reg = p.regions[r][c];
          regionCells.putIfAbsent(reg, () => []).add([r, c]);
        }
      }
    }
    for (final cells in regionCells.values) {
      if (cells.length > 1) {
        for (final cell in cells) {
          out.add('${cell[0]},${cell[1]}');
        }
      }
    }
    return out;
  }

  void _checkWin() {
    final p = widget.puzzle;
    int starCount = 0;
    for (final row in state) {
      for (final v in row) {
        if (v == 1) starCount++;
      }
    }
    if (starCount != _n) return;
    if (_conflicts().isNotEmpty) return;
    // rows/cols each exactly one star (already implied by no conflicts +
    // count == n, but double check regions too)
    final regionCount = <int, int>{};
    for (int r = 0; r < _n; r++) {
      for (int c = 0; c < _n; c++) {
        if (state[r][c] == 1) {
          final reg = p.regions[r][c];
          regionCount[reg] = (regionCount[reg] ?? 0) + 1;
        }
      }
    }
    if (regionCount.length != _n) return;
    won = true;
    widget.audio.win();
    final stars = _starRating();
    context.read<ProgressService>().recordWin(p.id, stars);
    Future.delayed(const Duration(milliseconds: 300), _showWinSheet);
  }

  int _starRating() {
    final cells = _n * _n;
    if (moves <= cells) return 3;
    if (moves <= (cells * 1.4).round()) return 2;
    return 1;
  }

  void _showWinSheet() {
    final stars = _starRating();
    showModalBottomSheet(
      context: context,
      backgroundColor: Palette.panel,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Constellation Complete',
                style: TextStyle(
                    color: Palette.cream,
                    fontSize: 22,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    i < stars ? Icons.star : Icons.star_border,
                    color: i < stars ? Palette.starGold : Palette.haze,
                    size: 44,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Solved in $moves taps',
                style: const TextStyle(color: Palette.haze, fontSize: 14)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Palette.cream,
                      side: const BorderSide(color: Palette.line),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pop();
                    },
                    child: const Text('Levels'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Palette.starGold,
                      foregroundColor: Palette.void_,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pop();
                      widget.onNext?.call();
                    },
                    child: const Text('Next'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _reset() {
    setState(() {
      state = List.generate(_n, (_) => List.filled(_n, 0));
      moves = 0;
      won = false;
    });
    widget.audio.tap();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.puzzle;
    final conflicts = _conflicts();
    return Scaffold(
      backgroundColor: Palette.void_,
      appBar: AppBar(
        backgroundColor: Palette.void_,
        elevation: 0,
        foregroundColor: Palette.cream,
        title: Text('Level ${p.id + 1}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reset),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Tap to place exactly ${p.n} stars: one per row, column, and '
                'colored region. Stars can\'t touch, even diagonally.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Palette.haze.withValues(alpha: 0.9),
                    fontSize: 12.5,
                    height: 1.4),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Center(
                child: LayoutBuilder(builder: (context, cons) {
                  final side = (cons.maxWidth < cons.maxHeight
                          ? cons.maxWidth
                          : cons.maxHeight) -
                      32;
                  final cell = side / _n;
                  return GestureDetector(
                    onTapUp: (d) {
                      final c = (d.localPosition.dx / cell)
                          .floor()
                          .clamp(0, _n - 1);
                      final r = (d.localPosition.dy / cell)
                          .floor()
                          .clamp(0, _n - 1);
                      _onTap(r, c);
                    },
                    child: CustomPaint(
                      size: Size(side, side),
                      painter: BoardPainter(
                        puzzle: p,
                        state: state,
                        conflicts: conflicts,
                      ),
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Taps: $moves',
                      style: const TextStyle(color: Palette.haze, fontSize: 14)),
                  Text(p.tier.toUpperCase(),
                      style: TextStyle(
                          color: Palette.tierColors[p.tier],
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
