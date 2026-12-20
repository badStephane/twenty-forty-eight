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

/// Every value a spawner produces over [rounds] fresh spawns.
List<int> spawnedValues(Difficulty difficulty,
    {int rounds = 400, int seed = 3}) {
  final TileSpawner spawner =
      TileSpawner(random: Random(seed), difficulty: difficulty);
  return <int>[
    for (int i = 0; i < rounds; i++)
      valuesOn(spawner.spawn(Board.empty(4))).single,
  ];
}

/// How many [value]s a spawner produces over [rounds] fresh spawns.
int countOf(int value, Difficulty difficulty,
        {int rounds = 400, int seed = 3}) =>
    spawnedValues(difficulty, rounds: rounds, seed: seed)
        .where((int spawned) => spawned == value)
        .length;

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
      expect(countOf(4, Difficulty.easy), 0);
    });

    test('hard deals far more 4s than classic', () {
      expect(countOf(4, Difficulty.hard),
          greaterThan(countOf(4, Difficulty.classic)));
    });

    test('every level\'s odds add up to one', () {
      for (final Difficulty difficulty in Difficulty.values) {
        final double total = difficulty.spawnWeights.values
            .fold<double>(0, (double sum, double w) => sum + w);
        expect(total, closeTo(1.0, 1e-9), reason: difficulty.name);
      }
    });

    test('only chaos departs from the spec\'s 2s and 4s', () {
      // The core brief fixes tile values at 2 or 4. Chaos is the bonus
      // option that relaxes it, and must be the only one that does.
      for (final Difficulty difficulty in Difficulty.values) {
        if (difficulty == Difficulty.chaos) continue;
        expect(difficulty.spawnWeights.keys, everyElement(anyOf(2, 4)),
            reason: difficulty.name);
      }
    });
  });

  group('Chaos', () {
    test('deals 8s, which no other level does', () {
      expect(countOf(8, Difficulty.chaos), greaterThan(0));
      for (final Difficulty difficulty in Difficulty.values) {
        if (difficulty == Difficulty.chaos) continue;
        expect(countOf(8, difficulty), 0, reason: difficulty.name);
      }
    });

    test('deals nothing but 2s, 4s and 8s', () {
      expect(spawnedValues(Difficulty.chaos), everyElement(anyOf(2, 4, 8)));
    });

    test('deals 8s less often than 2s, so the board stays playable', () {
      expect(
          countOf(8, Difficulty.chaos), lessThan(countOf(2, Difficulty.chaos)));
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
