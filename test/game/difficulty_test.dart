import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/difficulty_store.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/tile.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

/// Values of every tile on [board].
List<int> valuesOn(Board board) => <int>[
      for (final Tile? tile in board.cells)
        if (tile != null) tile.value,
    ];

/// How many 4s a spawner produces over [rounds] fresh spawns.
int countFours(Difficulty difficulty, {int rounds = 400, int seed = 3}) {
  final TileSpawner spawner =
      TileSpawner(random: Random(seed), difficulty: difficulty);
  int fours = 0;
  for (int i = 0; i < rounds; i++) {
    final Board board = spawner.spawn(Board.empty(4));
    if (valuesOn(board).single == 4) fours++;
  }
  return fours;
}

void main() {
  group('Difficulty', () {
    test('classic keeps the original game\'s odds', () {
      expect(Difficulty.classic.fourProbability, 0.1);
    });

    test('gets harder in order', () {
      expect(Difficulty.easy.fourProbability,
          lessThan(Difficulty.classic.fourProbability));
      expect(Difficulty.classic.fourProbability,
          lessThan(Difficulty.hard.fourProbability));
    });

    test('easy never deals a 4, which is what makes it easy', () {
      expect(countFours(Difficulty.easy), 0);
    });

    test('hard deals far more 4s than classic', () {
      expect(countFours(Difficulty.hard),
          greaterThan(countFours(Difficulty.classic)));
    });
  });

  group('Changing difficulty', () {
    test('deals a fresh game, keeping the board size', () async {
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(1)),
        bestScoreStore: InMemoryBestScoreStore(),
        boardSize: 5,
      );

      await controller.changeDifficulty(Difficulty.hard);

      expect(controller.difficulty, Difficulty.hard);
      expect(controller.boardSize, 5);
      expect(controller.state.score, 0);
    });

    test('does nothing when it is already the current level', () async {
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(1)),
        bestScoreStore: InMemoryBestScoreStore(),
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
        ]),
      );
      final Board before = controller.state.board;

      await controller.changeDifficulty(Difficulty.classic);

      // Same instance: tapping the level you are on must not wipe your game.
      expect(identical(controller.state.board, before), isTrue);
    });

    test('keeps tile ids unique after the new deal', () async {
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(2)),
        bestScoreStore: InMemoryBestScoreStore(),
      );

      await controller.changeDifficulty(Difficulty.hard);

      final List<int> ids = <int>[
        for (final Tile? tile in controller.state.board.cells)
          if (tile != null) tile.id,
      ];
      expect(ids.toSet(), hasLength(ids.length), reason: 'ids: $ids');
    });

    test('remembers the choice', () async {
      final InMemoryDifficultyStore store = InMemoryDifficultyStore();
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(1)),
        bestScoreStore: InMemoryBestScoreStore(),
        difficultyStore: store,
      );

      await controller.changeDifficulty(Difficulty.hard);

      expect(await store.load(), Difficulty.hard);
    });

    test('adopts the stored choice at startup', () async {
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(1)),
        bestScoreStore: InMemoryBestScoreStore(),
        difficultyStore: InMemoryDifficultyStore(Difficulty.easy),
      );

      await controller.loadDifficulty();

      expect(controller.difficulty, Difficulty.easy);
    });
  });

  group('Best scores', () {
    test('are kept per difficulty, not shared across levels', () async {
      final BestScoreStore store = InMemoryBestScoreStore();
      await store.save(4, Difficulty.easy, 900);
      await store.save(4, Difficulty.hard, 50);

      expect(await store.load(4, Difficulty.easy), 900);
      expect(await store.load(4, Difficulty.hard), 50);
      expect(await store.load(4, Difficulty.classic), 0);
    });

    test('the controller reloads the record for the level it switches to',
        () async {
      final BestScoreStore store = InMemoryBestScoreStore();
      await store.save(4, Difficulty.hard, 777);
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(1)),
        bestScoreStore: store,
      );

      await controller.changeDifficulty(Difficulty.hard);

      expect(controller.state.bestScore, 777);
    });
  });
}
