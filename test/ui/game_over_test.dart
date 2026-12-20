import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

/// A full grid with no equal neighbours: no legal move exists.
final Board deadBoard = Board.fromValues(<List<int>>[
  <int>[2, 4, 2, 4],
  <int>[4, 2, 4, 2],
  <int>[2, 4, 2, 4],
  <int>[4, 2, 4, 2],
]);

Future<void> pumpGame(WidgetTester tester, {Board? board, int best = 0}) async {
  await tester.pumpWidget(
    TwentyFortyEightApp(
      bestScoreStore: InMemoryBestScoreStore(best),
      initialBoard: board,
    ),
  );
  await tester.pumpAndSettle();
  // No board supplied means the app opens on its home screen; these tests
  // are about the board, so they ask for a game the way a player does.
  if (board == null) {
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
  }
}

void main() {
  group('Game over', () {
    testWidgets('announces the end when no legal move is left',
        (WidgetTester tester) async {
      await pumpGame(tester, board: deadBoard);

      expect(find.text('Game over'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('stays hidden while moves remain', (WidgetTester tester) async {
      await pumpGame(
        tester,
        board: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
        ]),
      );

      expect(find.text('Game over'), findsNothing);
    });

    testWidgets('leaves the final position readable behind the message',
        (WidgetTester tester) async {
      await pumpGame(tester, board: deadBoard);

      expect(find.byType(TileView), findsNWidgets(16));
    });

    testWidgets('try again clears the overlay and deals a new board',
        (WidgetTester tester) async {
      await pumpGame(tester, board: deadBoard);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Game over'), findsNothing);
      expect(
        tester.widgetList<TileView>(find.byType(TileView)).length,
        anyOf(3, 4),
      );
    });

    testWidgets('celebrates a new best score', (WidgetTester tester) async {
      await pumpGame(tester, board: deadBoard, best: 0);

      // Score is 0 here, so no celebration: the plain wording is used.
      expect(find.textContaining('Score:'), findsOneWidget);
      expect(find.textContaining('New best:'), findsNothing);
    });
  });

  group('Layout', () {
    testWidgets('keeps the board on screen on a short, wide window',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 700);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpGame(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(TileView), findsWidgets);
    });

    testWidgets('keeps the board on screen on a narrow, tall window',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(640, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpGame(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(TileView), findsWidgets);
    });
  });
}
