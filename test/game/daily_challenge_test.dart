import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/daily_best_store.dart';
import 'package:twenty_forty_eight/game/daily_challenge.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/game/tile.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

final DateTime theDay = DateTime(2026, 12, 20);
final DateTime theNextDay = DateTime(2026, 12, 21);

GameController buildController({
  DailyBestStore? dailyBests,
  SavedGameStore? savedGames,
  BestScoreStore? bestScores,
  int seed = 1,
}) {
  return GameController(
    spawner: TileSpawner(random: Random(seed)),
    bestScoreStore: bestScores ?? InMemoryBestScoreStore(),
    dailyBestStore: dailyBests ?? InMemoryDailyBestStore(),
    savedGameStore: savedGames ?? InMemorySavedGameStore(),
  );
}

List<List<int>> valuesOf(GameController c) => c.state.board.toValues();

void main() {
  group('DailyChallenge', () {
    test('is the same challenge for the same calendar day', () {
      expect(
        DailyChallenge.on(DateTime(2026, 12, 20, 6, 30)).seed,
        DailyChallenge.on(DateTime(2026, 12, 20, 23, 59)).seed,
      );
    });

    test('is a different challenge the next day', () {
      expect(
        DailyChallenge.on(theDay).seed,
        isNot(DailyChallenge.on(theNextDay).seed),
      );
    });

    test('keys itself by date, for storage that reads plainly', () {
      expect(DailyChallenge.on(DateTime(2026, 1, 5)).key, '2026-01-05');
    });
  });

  group('Starting the daily challenge', () {
    test('deals the same board to everyone playing that day', () async {
      final GameController first = buildController(seed: 1);
      final GameController second = buildController(seed: 999);

      await first.startDailyChallenge(theDay);
      await second.startDailyChallenge(theDay);

      expect(valuesOf(first), valuesOf(second));
    });

    test('keeps the games in step move after move', () async {
      final GameController first = buildController(seed: 1);
      final GameController second = buildController(seed: 999);
      await first.startDailyChallenge(theDay);
      await second.startDailyChallenge(theDay);

      for (final Direction direction in <Direction>[
        Direction.left,
        Direction.up,
        Direction.right,
        Direction.down,
        Direction.left,
      ]) {
        first.move(direction);
        second.move(direction);
        expect(valuesOf(first), valuesOf(second));
      }
    });

    test('deals a different board tomorrow', () async {
      final GameController today = buildController();
      final GameController tomorrow = buildController();

      await today.startDailyChallenge(theDay);
      await tomorrow.startDailyChallenge(theNextDay);

      expect(valuesOf(today), isNot(valuesOf(tomorrow)));
    });

    test('pins the board size and level, or scores would not compare',
        () async {
      final GameController controller = buildController();
      await controller.changeBoardSize(6);
      await controller.changeDifficulty(Difficulty.chaos);

      await controller.startDailyChallenge(theDay);

      expect(controller.boardSize, 4);
      expect(controller.difficulty, Difficulty.classic);
    });

    test('refuses to change size or level while it runs', () async {
      final GameController controller = buildController();
      await controller.startDailyChallenge(theDay);

      await controller.changeBoardSize(6);
      await controller.changeDifficulty(Difficulty.hard);

      expect(controller.boardSize, 4);
      expect(controller.difficulty, Difficulty.classic);
    });

    test('a restart replays the very same board', () async {
      final GameController controller = buildController();
      await controller.startDailyChallenge(theDay);
      final List<List<int>> opening = valuesOf(controller);
      controller.move(Direction.left);

      controller.restart();

      expect(valuesOf(controller), opening);
    });

    test('gives every tile a distinct id after a replay', () async {
      final GameController controller = buildController();
      await controller.startDailyChallenge(theDay);
      controller.move(Direction.left);
      controller.restart();
      controller.move(Direction.left);

      final List<int> ids = <int>[
        for (final Tile? tile in controller.state.board.cells)
          if (tile != null) tile.id,
      ];
      expect(ids.toSet(), hasLength(ids.length), reason: 'ids: $ids');
    });
  });

  group('The daily best score', () {
    test('is kept for the day it was set', () async {
      final InMemoryDailyBestStore store = InMemoryDailyBestStore();
      final GameController controller = buildController(dailyBests: store);

      await controller.startDailyChallenge(theDay);
      for (final Direction direction in <Direction>[
        Direction.left,
        Direction.up,
        Direction.right,
        Direction.down,
        Direction.left,
        Direction.up,
      ]) {
        controller.move(direction);
      }
      await Future<void>.delayed(Duration.zero);

      expect(controller.state.score, greaterThan(0),
          reason: 'otherwise this asserts that 0 equals 0');
      expect(await store.load(DailyChallenge.on(theDay).key),
          controller.state.score);
    });

    test('is shown when today has been played before', () async {
      final InMemoryDailyBestStore store = InMemoryDailyBestStore();
      await store.save(DailyChallenge.on(theDay).key, 777);
      final GameController controller = buildController(dailyBests: store);

      await controller.startDailyChallenge(theDay);

      expect(controller.state.bestScore, 777);
    });

    test('does not leak into the free game record', () async {
      final BestScoreStore freeScores = InMemoryBestScoreStore();
      final GameController controller = buildController(bestScores: freeScores);

      await controller.startDailyChallenge(theDay);
      for (final Direction direction in <Direction>[
        Direction.left,
        Direction.up,
        Direction.right,
        Direction.down,
      ]) {
        controller.move(direction);
      }
      await Future<void>.delayed(Duration.zero);

      expect(controller.state.score, greaterThan(0));
      expect(await freeScores.load(4, Difficulty.classic), 0);
    });
  });

  group('Leaving the daily challenge', () {
    test('never writes the daily run into the saved game', () async {
      final InMemorySavedGameStore saves = InMemorySavedGameStore();
      final GameController controller = buildController(savedGames: saves);

      await controller.startDailyChallenge(theDay);
      controller.move(Direction.left);
      await Future<void>.delayed(Duration.zero);

      expect(await saves.load(), isNull,
          reason: 'a resumed daily would spawn differently and stop '
              'being the same challenge');
    });

    test('hands the free game back untouched', () async {
      final InMemorySavedGameStore saves = InMemorySavedGameStore();
      await saves.save(SavedGame(
        board: Board.fromValues(<List<int>>[
          <int>[8, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
        ]),
        score: 250,
      ));
      final GameController controller = buildController(savedGames: saves);

      await controller.startDailyChallenge(theDay);
      controller.move(Direction.left);
      await controller.leaveDailyChallenge();

      expect(controller.isPlayingDaily, isFalse);
      expect(controller.state.score, 250);
      expect(controller.state.board.highestValue, 8);
    });

    test('deals a fresh game when there was none to come back to', () async {
      final GameController controller = buildController();

      await controller.startDailyChallenge(theDay);
      await controller.leaveDailyChallenge();

      expect(controller.isPlayingDaily, isFalse);
      expect(controller.state.score, 0);
    });

    test('stops being deterministic once left', () async {
      final GameController first = buildController(seed: 1);
      final GameController second = buildController(seed: 999);
      await first.startDailyChallenge(theDay);
      await second.startDailyChallenge(theDay);

      await first.leaveDailyChallenge();
      await second.leaveDailyChallenge();

      // Different injected sources again, so the free games diverge.
      expect(valuesOf(first), isNot(valuesOf(second)));
    });
  });
}
