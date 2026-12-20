import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/move_result.dart';
import 'package:twenty_forty_eight/ui/motion_trail_painter.dart';

import 'board_view_test.dart' show pumpBoard;

/// Painters the board put on screen, trail ones only.
Iterable<MotionTrailPainter> trailPainters(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((CustomPaint paint) => paint.painter)
    .whereType<MotionTrailPainter>();

void main() {
  group('Trail intensity', () {
    test('is zero at both ends of the slide', () {
      expect(MotionTrailPainter.intensityAt(0), 0);
      expect(MotionTrailPainter.intensityAt(1), closeTo(0, 1e-9));
    });

    test('peaks mid-slide', () {
      expect(MotionTrailPainter.intensityAt(0.5), closeTo(1, 1e-9));
      expect(
        MotionTrailPainter.intensityAt(0.25),
        lessThan(MotionTrailPainter.intensityAt(0.5)),
      );
    });

    test('clamps values outside the slide instead of going negative', () {
      // sin(pi * 1.5) would be -1, which would mean a negative alpha.
      expect(MotionTrailPainter.intensityAt(1.5), closeTo(0, 1e-9));
      expect(MotionTrailPainter.intensityAt(-0.5), 0);
    });
  });

  group('Trail layer', () {
    testWidgets('is absent on a board at rest', (WidgetTester tester) async {
      await pumpBoard(
          tester,
          Board.fromValues(const <List<int>>[
            <int>[2, 0, 0, 0],
            <int>[0, 0, 0, 0],
            <int>[0, 0, 0, 0],
            <int>[0, 0, 0, 0],
          ]));
      await tester.pumpAndSettle();

      expect(trailPainters(tester), isEmpty);
    });

    testWidgets('appears while a slide is running',
        (WidgetTester tester) async {
      final Board start = Board.fromValues(const <List<int>>[
        <int>[2, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);
      await pumpBoard(tester, start);
      await tester.pumpAndSettle();

      final MoveResult result = start.move(Direction.right);
      await pumpBoard(tester, result.board, movements: result.movements);
      await tester.pump(const Duration(milliseconds: 60));

      final Iterable<MotionTrailPainter> painters = trailPainters(tester);
      expect(painters, hasLength(1));
      expect(painters.single.movements, result.movements);
      expect(painters.single.progress, greaterThan(0));

      await tester.pumpAndSettle();
      expect(trailPainters(tester), isEmpty);
    });

    testWidgets('stays absent when the swipe changed nothing',
        (WidgetTester tester) async {
      final Board packed = Board.fromValues(const <List<int>>[
        <int>[0, 0, 0, 2],
        <int>[0, 0, 0, 4],
        <int>[0, 0, 0, 2],
        <int>[0, 0, 0, 4],
      ]);
      await pumpBoard(tester, packed);
      await tester.pumpAndSettle();

      final MoveResult result = packed.move(Direction.right);
      expect(result.hasChanged, isFalse);

      await pumpBoard(tester, result.board, movements: result.movements);
      await tester.pump(const Duration(milliseconds: 60));

      expect(trailPainters(tester), isEmpty);
    });
  });
}
