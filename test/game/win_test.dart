import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/game_state.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

const List<int> emptyRow = <int>[0, 0, 0, 0];

GameController buildController({Board? initialBoard}) => GameController(
      spawner: TileSpawner(random: Random(1)),
      bestScoreStore: InMemoryBestScoreStore(),
      initialBoard: initialBoard,
    );

/// A board one left-swipe away from making the winning tile.
Board oneMoveFromWinning() => Board.fromValues(<List<int>>[
      <int>[1024, 1024, 0, 0],
      emptyRow,
      emptyRow,
      emptyRow,
    ]);

void main() {
  group('Winning', () {
    test('is reached by building the target tile', () {
      final GameController controller =
          buildController(initialBoard: oneMoveFromWinning());

      controller.move(Direction.left);

      expect(controller.state.status, GameStatus.won);
      expect(controller.state.hasWon, isTrue);
    });

    test('does not fire before the target is built', () {
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[512, 512, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      expect(controller.state.status, GameStatus.playing);
    });

    test('still counts the score for the winning merge', () {
      final GameController controller =
          buildController(initialBoard: oneMoveFromWinning());

      controller.move(Direction.left);

      expect(controller.state.score, GameController.winningValue);
    });
  });

  group('Playing on after a win', () {
    test('returns to play and does not announce the win twice', () {
      final GameController controller =
          buildController(initialBoard: oneMoveFromWinning());
      controller.move(Direction.left);

      controller.continuePlaying();
      expect(controller.state.status, GameStatus.playing);

      // Building a second 2048 must not interrupt the game again.
      controller.move(Direction.right);
      expect(controller.state.status, isNot(GameStatus.won));
    });

    test('keeps the won flag, which is a fact about the game', () {
      final GameController controller =
          buildController(initialBoard: oneMoveFromWinning());
      controller.move(Direction.left);

      controller.continuePlaying();

      expect(controller.state.hasWon, isTrue);
    });

    test('ends the game at once when there was no move left to make', () {
      // Winning on the very last legal move: continuing is impossible.
      // The freed cell is hemmed in by an 8 and a 16, so neither a 2 nor a
      // 4 can reopen the board.
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[1024, 1024, 4, 8],
          <int>[2, 8, 4, 16],
          <int>[4, 2, 8, 4],
          <int>[2, 4, 2, 8],
        ]),
      );

      controller.move(Direction.left);
      expect(controller.state.status, GameStatus.won,
          reason: 'the win is worth announcing even on the last move');

      controller.continuePlaying();

      expect(controller.state.status, GameStatus.gameOver);
    });

    test('a restart clears the win', () {
      final GameController controller =
          buildController(initialBoard: oneMoveFromWinning());
      controller.move(Direction.left);

      controller.restart();

      expect(controller.state.hasWon, isFalse);
      expect(controller.state.status, GameStatus.playing);
    });
  });

  group('Board.highestValue', () {
    test('is zero on an empty board', () {
      expect(Board.empty(4).highestValue, 0);
    });

    test('reports the largest tile', () {
      expect(
        Board.fromValues(<List<int>>[
          <int>[2, 64, 0, 0],
          <int>[0, 8, 0, 0],
          emptyRow,
          emptyRow,
        ]).highestValue,
        64,
      );
    });
  });
}
