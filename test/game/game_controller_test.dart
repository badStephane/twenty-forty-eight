import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/game_state.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

/// A store that fails on every call, to check the controller stays playable.
class _FailingBestScoreStore implements BestScoreStore {
  @override
  Future<int> load(int boardSize, Difficulty difficulty) async =>
      throw Exception('load failed');

  @override
  Future<void> save(int boardSize, Difficulty difficulty, int score) async =>
      throw Exception('save failed');
}

GameController buildController({
  Board? initialBoard,
  BestScoreStore? store,
  int seed = 1,
}) {
  return GameController(
    spawner: TileSpawner(random: Random(seed)),
    bestScoreStore: store ?? InMemoryBestScoreStore(),
    initialBoard: initialBoard,
  );
}

void main() {
  const List<int> emptyRow = <int>[0, 0, 0, 0];

  group('GameController — scoring', () {
    test('adds the value of merged tiles to the score', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      expect(controller.state.score, 4);
    });

    test('accumulates the score across several moves', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          <int>[4, 4, 0, 0],
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);
      final int afterFirst = controller.state.score;
      controller.move(Direction.up);

      expect(afterFirst, 12);
      expect(controller.state.score, greaterThanOrEqualTo(afterFirst));
    });

    test('raises the best score live, as soon as it is beaten', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      expect(controller.state.bestScore, 4);
    });

    test('keeps the previous best score when the new score is lower', () async {
      final GameController controller = buildController(
        store: InMemoryBestScoreStore(500),
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );
      await controller.loadBestScore();

      controller.move(Direction.left);

      expect(controller.state.score, 4);
      expect(controller.state.bestScore, 500);
    });
  });

  group('GameController — moves', () {
    test('spawns a new tile after a move that changed the board', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      // Two tiles merged into one, then one spawned: two tiles on the board.
      final int tileCount = 16 - controller.state.board.emptyIndices.length;
      expect(tileCount, 2);
    });

    test('does not spawn or score on a swipe that changes nothing', () {
      // Already packed against the right edge with no equal neighbours, so a
      // right swipe changes nothing — yet the game is far from over.
      final Board board = Board.fromValues(<List<int>>[
        <int>[0, 0, 2, 4],
        <int>[0, 0, 4, 2],
        <int>[0, 0, 2, 4],
        <int>[0, 0, 4, 2],
      ]);
      final GameController controller = buildController(initialBoard: board);
      final List<List<int>> before = controller.state.board.toValues();

      controller.move(Direction.right);

      expect(controller.state.board.toValues(), before);
      expect(controller.state.score, 0);
    });

    test('notifies listeners on a real move only', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 0, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.move(Direction.left); // tile already at the left edge: no-op
      expect(notifications, 0);

      controller.move(Direction.right); // slides: a real move
      expect(notifications, 1);
    });

    test('exposes the movements of the last move for animation', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[0, 0, 0, 2],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      expect(controller.lastMovements, isNotEmpty);
      expect(controller.lastMovements.first.from, 3);
      expect(controller.lastMovements.first.to, 0);
    });
  });

  group('GameController — game over', () {
    test('ends the game when the last move leaves no legal move', () {
      // One empty cell, and no equal neighbours once it is filled.
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[4, 2, 4, 2],
          <int>[2, 4, 2, 4],
          <int>[4, 2, 4, 2],
          <int>[2, 4, 2, 0],
        ]),
      );

      controller.move(Direction.right);

      // The spawned tile may or may not create a pair, so assert the
      // invariant rather than a fixed outcome.
      expect(
        controller.state.isGameOver,
        equals(!controller.state.board.hasMove),
      );
    });

    test('reports game over for a board that already has no legal move', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 4, 2, 4],
          <int>[4, 2, 4, 2],
          <int>[2, 4, 2, 4],
          <int>[4, 2, 4, 2],
        ]),
      );

      expect(controller.state.isGameOver, isTrue);
    });

    test('ignores moves once the game is over', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 4, 2, 4],
          <int>[4, 2, 4, 2],
          <int>[2, 4, 2, 4],
          <int>[4, 2, 4, 2],
        ]),
      );
      final List<List<int>> before = controller.state.board.toValues();
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.move(Direction.up);

      expect(controller.state.board.toValues(), before);
      expect(notifications, 0);
    });
  });

  group('GameController — restart', () {
    test('resets the score and deals a fresh board', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );
      controller.move(Direction.left);

      controller.restart();

      expect(controller.state.score, 0);
      expect(controller.state.status, GameStatus.playing);
      final int tileCount = 16 - controller.state.board.emptyIndices.length;
      expect(
        tileCount,
        anyOf(TileSpawner.minStartingTiles, TileSpawner.maxStartingTiles),
      );
    });

    test('keeps the best score across a restart', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );
      controller.move(Direction.left);

      controller.restart();

      expect(controller.state.bestScore, 4);
    });
  });

  group('GameController — board size', () {
    test('starts on a 4x4 board by default', () {
      final GameController controller = buildController();

      expect(controller.boardSize, 4);
      expect(controller.state.board.size, 4);
    });

    test('switching size deals a fresh board of that size', () async {
      final GameController controller = buildController();

      await controller.changeBoardSize(6);

      expect(controller.boardSize, 6);
      expect(controller.state.board.size, 6);
      expect(controller.state.score, 0);
    });

    test('keeps a separate best score per size', () async {
      final BestScoreStore store = InMemoryBestScoreStore();
      await store.save(4, Difficulty.classic, 900);
      await store.save(6, Difficulty.classic, 50);
      final GameController controller = buildController(store: store);
      await controller.loadBestScore();
      expect(controller.state.bestScore, 900);

      await controller.changeBoardSize(6);

      // The 4x4 record must not follow the player onto a bigger board.
      expect(controller.state.bestScore, 50);
    });

    test('choosing the size already in play leaves the game alone', () async {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
        ]),
      );
      controller.move(Direction.left);
      final int scoreBefore = controller.state.score;

      await controller.changeBoardSize(4);

      expect(controller.state.score, scoreBefore);
    });

    test('refuses a size the game does not support', () {
      final GameController controller = buildController();

      expect(() => controller.changeBoardSize(3), throwsArgumentError);
    });
  });

  group('GameController — storage failures', () {
    test('still starts when the best score cannot be loaded', () async {
      final GameController controller =
          buildController(store: _FailingBestScoreStore());

      await controller.loadBestScore();

      expect(controller.state.bestScore, 0);
      expect(controller.state.status, GameStatus.playing);
    });
  });
}
