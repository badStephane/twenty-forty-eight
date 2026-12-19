import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/move_result.dart';
import 'package:twenty_forty_eight/ui/board_view.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

Future<void> pumpBoard(
  WidgetTester tester,
  Board board, {
  List<TileMovement> movements = const <TileMovement>[],
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 400,
          child: BoardView(board: board, movements: movements),
        ),
      ),
    ),
  );
}

List<int> renderedValues(WidgetTester tester) => tester
    .widgetList<TileView>(find.byType(TileView))
    .map((TileView view) => view.tile.value)
    .toList()
  ..sort();

/// Left position of the tile holding [value], in board coordinates.
double leftOf(WidgetTester tester, int value) {
  final Finder tile = find.byWidgetPredicate(
    (Widget w) => w is TileView && w.tile.value == value,
  );
  return tester.getTopLeft(tile).dx;
}

void main() {
  group('BoardView', () {
    testWidgets('draws one tile per occupied cell and no more',
        (WidgetTester tester) async {
      await pumpBoard(
        tester,
        Board.fromValues(<List<int>>[
          <int>[2, 0, 0, 4],
          <int>[0, 0, 0, 0],
          <int>[0, 8, 0, 0],
          <int>[0, 0, 0, 0],
        ]),
      );

      expect(renderedValues(tester), <int>[2, 4, 8]);
    });

    testWidgets('shows the pre-merge values while the slide is running',
        (WidgetTester tester) async {
      final Board before = Board.fromValues(<List<int>>[
        <int>[2, 0, 0, 2],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);
      await pumpBoard(tester, before);
      final MoveResult result = before.move(Direction.left);

      await pumpBoard(tester, result.board, movements: result.movements);
      // Part-way through the slide.
      await tester.pump(const Duration(milliseconds: 40));

      // Both original 2s are still on screen, travelling; the 4 has not
      // appeared yet.
      expect(renderedValues(tester), <int>[2, 2]);
    });

    testWidgets('shows the merged value once the slide has finished',
        (WidgetTester tester) async {
      final Board before = Board.fromValues(<List<int>>[
        <int>[2, 0, 0, 2],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);
      await pumpBoard(tester, before);
      final MoveResult result = before.move(Direction.left);

      await pumpBoard(tester, result.board, movements: result.movements);
      await tester.pumpAndSettle();

      expect(renderedValues(tester), <int>[4]);
    });

    testWidgets('moves a sliding tile towards its destination',
        (WidgetTester tester) async {
      final Board before = Board.fromValues(<List<int>>[
        <int>[0, 0, 0, 2],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);
      await pumpBoard(tester, before);
      final double startLeft = leftOf(tester, 2);
      final MoveResult result = before.move(Direction.left);

      await pumpBoard(tester, result.board, movements: result.movements);
      await tester.pump(const Duration(milliseconds: 40));
      final double midLeft = leftOf(tester, 2);
      await tester.pumpAndSettle();
      final double endLeft = leftOf(tester, 2);

      expect(midLeft, lessThan(startLeft));
      expect(endLeft, lessThan(midLeft));
    });

    testWidgets('does not animate when the swipe changed nothing',
        (WidgetTester tester) async {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
      ]);
      await pumpBoard(tester, board);
      // Let the tiles finish popping in, or that animation would be mistaken
      // for a slide.
      await tester.pumpAndSettle();
      final MoveResult result = board.move(Direction.left);

      await pumpBoard(tester, result.board, movements: result.movements);

      // The no-op returned the same board instance, so nothing should be in
      // flight.
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
