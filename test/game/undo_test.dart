import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/game_state.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

const List<int> emptyRow = <int>[0, 0, 0, 0];

GameController buildController({
  Board? initialBoard,
  SavedGameStore? savedGames,
}) {
  return GameController(
    spawner: TileSpawner(random: Random(1)),
    bestScoreStore: InMemoryBestScoreStore(),
    savedGameStore: savedGames ?? InMemorySavedGameStore(),
    initialBoard: initialBoard,
  );
}

Board pairBoard() => Board.fromValues(<List<int>>[
      <int>[2, 2, 0, 0],
      emptyRow,
      emptyRow,
      emptyRow,
    ]);

void main() {
  group('Undo availability', () {
    test('is off before anything has been played', () {
      expect(buildController().canUndo, isFalse);
    });

    test('turns on after a move that changed the board', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());

      controller.move(Direction.left);

      expect(controller.canUndo, isTrue);
    });

    test('stays off after a swipe that changed nothing', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[0, 0, 0, 2],
          <int>[0, 0, 0, 4],
          <int>[0, 0, 0, 2],
          <int>[0, 0, 0, 4],
        ]),
      );

      controller.move(Direction.right);

      expect(controller.canUndo, isFalse);
    });

    test('goes off again once used: one step back, not a rewind', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      controller.move(Direction.left);

      controller.undo();

      expect(controller.canUndo, isFalse);
    });

    test('a second undo does nothing at all', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      controller.move(Direction.left);
      controller.undo();
      final Board afterUndo = controller.state.board;

      controller.undo();

      expect(identical(controller.state.board, afterUndo), isTrue);
    });
  });

  group('Undoing', () {
    test('puts the board back exactly as it was', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      final List<List<int>> before = controller.state.board.toValues();

      controller.move(Direction.left);
      controller.undo();

      expect(controller.state.board.toValues(), before);
    });

    test('takes the score back with it', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());

      controller.move(Direction.left);
      expect(controller.state.score, 4);
      controller.undo();

      expect(controller.state.score, 0);
    });

    test('leaves the best score standing: it really was reached', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      controller.move(Direction.left);
      final int best = controller.state.bestScore;

      controller.undo();

      expect(best, 4);
      expect(controller.state.bestScore, 4);
    });

    test('rescues a game that had just ended', () {
      // One left swipe fills the board dead: the freed cell is hemmed in
      // by an 8 and a 16, so neither a 2 nor a 4 can reopen it.
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 2, 8],
          <int>[2, 8, 4, 16],
          <int>[4, 2, 8, 4],
          <int>[2, 4, 2, 8],
        ]),
      );

      controller.move(Direction.left);
      expect(controller.state.isGameOver, isTrue,
          reason: 'the test is pointless unless the game really ended');

      controller.undo();

      expect(controller.state.status, GameStatus.playing);
      expect(controller.state.isGameOver, isFalse);
    });

    test('lets play carry on afterwards', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      controller.move(Direction.left);
      controller.undo();

      controller.move(Direction.left);

      expect(controller.state.score, 4);
    });

    test('writes the restored game out, so a relaunch agrees', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      final GameController controller =
          buildController(initialBoard: pairBoard(), savedGames: store);
      controller.move(Direction.left);
      await Future<void>.delayed(Duration.zero);

      controller.undo();
      await Future<void>.delayed(Duration.zero);

      expect((await store.load())!.score, 0);
    });
  });

  group('Undo is cleared by', () {
    test('a restart', () {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      controller.move(Direction.left);

      controller.restart();

      expect(controller.canUndo, isFalse);
    });

    test('changing board size', () async {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      controller.move(Direction.left);

      await controller.changeBoardSize(5);

      expect(controller.canUndo, isFalse);
    });

    test('changing difficulty', () async {
      final GameController controller =
          buildController(initialBoard: pairBoard());
      controller.move(Direction.left);

      await controller.changeDifficulty(Difficulty.hard);

      expect(controller.canUndo, isFalse);
    });
  });
}
