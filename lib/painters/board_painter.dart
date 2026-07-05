import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/puzzle.dart';
import '../services/palette.dart';

/// Cell state: 0 = unknown, 1 = star, 2 = marked empty (dot)
class BoardPainter extends CustomPainter {
  final Puzzle puzzle;
  final List<List<int>> state;
  final Set<String> conflicts;

  BoardPainter({
    required this.puzzle,
    required this.state,
    required this.conflicts,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.n;
    final cell = size.width / n;

    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final region = puzzle.regions[r][c];
        final tint = Palette.regionTints[region % Palette.regionTints.length];
        final isConf = conflicts.contains('$r,$c');
        final fill = isConf ? Color.lerp(tint, Palette.coral, 0.55)! : tint;
        canvas.drawRect(rect, Paint()..color = fill);

        final s = state[r][c];
        if (s == 1) {
          _drawStar(canvas, rect.center, cell * 0.28, Palette.starGold);
        } else if (s == 2) {
          canvas.drawCircle(rect.center, cell * 0.06,
              Paint()..color = Palette.haze.withValues(alpha: 0.7));
        }
      }
    }

    final thin = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (int r = 0; r <= n; r++) {
      canvas.drawLine(Offset(0, r * cell), Offset(size.width, r * cell), thin);
    }
    for (int c = 0; c <= n; c++) {
      canvas.drawLine(Offset(c * cell, 0), Offset(c * cell, size.height), thin);
    }

    final thick = Paint()
      ..color = Palette.cream.withValues(alpha: 0.85)
      ..strokeWidth = 2.6;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final id = puzzle.regions[r][c];
        if (c == n - 1 || puzzle.regions[r][c + 1] != id) {
          canvas.drawLine(Offset((c + 1) * cell, r * cell),
              Offset((c + 1) * cell, (r + 1) * cell), thick);
        }
        if (c == 0 || puzzle.regions[r][c - 1] != id) {
          canvas.drawLine(Offset(c * cell, r * cell),
              Offset(c * cell, (r + 1) * cell), thick);
        }
        if (r == n - 1 || puzzle.regions[r + 1][c] != id) {
          canvas.drawLine(Offset(c * cell, (r + 1) * cell),
              Offset((c + 1) * cell, (r + 1) * cell), thick);
        }
        if (r == 0 || puzzle.regions[r - 1][c] != id) {
          canvas.drawLine(Offset(c * cell, r * cell),
              Offset((c + 1) * cell, r * cell), thick);
        }
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    const points = 5;
    final paint = Paint()..color = color;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.42;
      final angle = (i * math.pi / points) - math.pi / 2;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BoardPainter old) =>
      old.state != state || old.conflicts != conflicts || old.puzzle != puzzle;
}
