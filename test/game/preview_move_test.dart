import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/move_result.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

GameController controllerOn(List<List<int>> values) => GameController(
      spawner: TileSpawner(random: Random(1)),
      bestScoreStore: InMemoryBestScoreStore(),
      initialBoard: Board.fromValues(values),
    );

final List<List<int>> oneTileTopLeft = <List<int>>[
  <int>[2, 0, 0, 0],
  <int>[0, 0, 0, 0],
  <int>[0, 0, 0, 0],
  <int>[0, 0, 0, 0],
];

void main() {
  group('GameController.previewMove', () {
    test('describes the move without playing it', () {
      final GameController controller = controllerOn(oneTileTopLeft);
      final List<List<int>> before = controller.state.board.toValues();

      final List<TileMovement> movements =
          controller.previewMove(Direction.right);

      expect(movements, hasLength(1));
      expect(movements.single.from, 0);
      expect(movements.single.to, 3);
      expect(controller.state.board.toValues(), before,
          reason: 'asking what a move would do must change nothing');
      expect(controller.state.score, 0);
    });

    test('is empty when the board cannot move that way', () {
      final GameController controller = controllerOn(oneTileTopLeft);

      expect(controller.previewMove(Direction.left), isEmpty);
      expect(controller.previewMove(Direction.up), isEmpty);
    });

    test('reports the merge a move would make', () {
      final GameController controller = controllerOn(<List<int>>[
        <int>[2, 2, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final List<TileMovement> movements =
          controller.previewMove(Direction.left);

      expect(movements.any((TileMovement m) => m.isMerged), isTrue);
      expect(movements.any((TileMovement m) => m.isAbsorbed), isTrue);
      // Pre-merge values, as the animation needs them.
      expect(movements.every((TileMovement m) => m.value == 2), isTrue);
      expect(controller.state.score, 0, reason: 'the merge has not happened');
    });

    test('offers nothing once the game is over', () {
      final GameController controller = controllerOn(<List<int>>[
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
      ]);
      expect(controller.state.isGameOver, isTrue);

      for (final Direction direction in Direction.values) {
        expect(controller.previewMove(direction), isEmpty);
      }
    });

    test('offers nothing while the win is on screen', () {
      final GameController controller = controllerOn(<List<int>>[
        <int>[1024, 1024, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);
      controller.move(Direction.left);
      expect(controller.state.isWon, isTrue);

      // The overlay covers the board; dragging behind it would move tiles
      // the player cannot see.
      expect(controller.previewMove(Direction.right), isEmpty);
    });
  });
}
