import 'dart:math';

import 'package:flutter/material.dart';

import '../game/move_result.dart';
import 'app_theme.dart';

/// Draws speed streaks behind the tiles that are moving.
///
/// One painter for the whole board rather than a trail widget per tile: the
/// streaks spill outside a tile's own cell, so painting them inside it would
/// mean clipping or oversized boxes.
class MotionTrailPainter extends CustomPainter {
  const MotionTrailPainter({
    required this.movements,
    required this.progress,
    required this.boardSize,
    required this.gap,
    required this.cell,
  });

  final List<TileMovement> movements;

  /// How far through the slide we are, 0 to 1.
  final double progress;

  final int boardSize;
  final double gap;
  final double cell;

  /// Offsets across the direction of travel, as a share of a cell, and the
  /// length of the streak at each, so the bundle is not a solid block.
  static const List<(double across, double length)> _streaks =
      <(double, double)>[
    (-0.26, 0.55),
    (-0.08, 0.95),
    (0.12, 0.40),
    (0.28, 0.75),
  ];

  static const double _maxOpacity = 0.75;
  static const double _strokeFactor = 0.055;

  /// Gap between the tile's trailing edge and where its streaks start.
  static const double _standoffFactor = 0.12;

  /// Streaks swell as the tile picks up speed and are gone by the time it
  /// settles, so nothing lingers on a board at rest.
  static double intensityAt(double progress) => sin(pi * progress.clamp(0, 1));

  @override
  void paint(Canvas canvas, Size size) {
    final double intensity = intensityAt(progress);
    if (intensity <= 0.01) return;

    final Paint paint = Paint()
      ..color = AppTheme.motionTrail.withValues(alpha: _maxOpacity * intensity)
      ..strokeWidth = cell * _strokeFactor
      ..strokeCap = StrokeCap.round;

    for (final TileMovement move in movements) {
      if (!move.hasMoved) continue;
      _paintTrail(canvas, paint, move, intensity);
    }
  }

  void _paintTrail(
    Canvas canvas,
    Paint paint,
    TileMovement move,
    double intensity,
  ) {
    final Offset from = _centreOf(move.from);
    final Offset to = _centreOf(move.to);
    final Offset travel = to - from;
    final double distance = travel.distance;
    if (distance == 0) return;

    final Offset heading = travel / distance;
    final Offset across = Offset(-heading.dy, heading.dx);
    final Offset centre = from + travel * progress.clamp(0.0, 1.0);

    // Longer journeys streak further, but never past where the tile set off.
    final double travelled = distance * progress.clamp(0.0, 1.0);
    final double reach = min(cell * 1.1 * intensity, travelled);
    final Offset tailStart =
        centre - heading * (cell * (0.5 + _standoffFactor));

    for (final (double offset, double share) in _streaks) {
      final Offset start = tailStart + across * (offset * cell);
      final Offset end = start - heading * (reach * share);
      canvas.drawLine(start, end, paint);
    }
  }

  Offset _centreOf(int cellIndex) {
    final int row = cellIndex ~/ boardSize;
    final int col = cellIndex % boardSize;
    return Offset(
      gap + col * (cell + gap) + cell / 2,
      gap + row * (cell + gap) + cell / 2,
    );
  }

  @override
  bool shouldRepaint(MotionTrailPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.movements != movements ||
      oldDelegate.cell != cell;
}
