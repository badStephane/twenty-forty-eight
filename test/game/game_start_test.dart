import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/daily_challenge.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/difficulty_store.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/game_start.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

/// The home screen asks for a game; these are the three things it can ask
/// for. `start` stays the single startup path — the intent only chooses
/// which game it brings up.
GameController controllerWith({
  SavedGameStore? savedGameStore,
  DifficultyStore? difficultyStore,
  BestScoreStore? bestScoreStore,
}) =>
    GameController(
      spawner: TileSpawner(random: Random(1)),
      bestScoreStore: bestScoreStore ?? InMemoryBestScoreStore(),
      savedGameStore: savedGameStore ?? InMemorySavedGameStore(),
      difficultyStore: difficultyStore ?? InMemoryDifficultyStore(),
    );

SavedGame savedFourByFour({int score = 120}) => SavedGame(
      board: Board.fromValues(const <List<int>>[
        <int>[8, 0, 0, 4],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]),
      score: score,
      difficulty: Difficulty.hard,
      hasWon: false,
    );

void main() {
  group('GameStart.resume', () {
    test('puts the saved game back, as the bare start always did', () async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(savedFourByFour());
      final GameController controller = controllerWith(savedGameStore: saved);

      await controller.start(const GameStart.resume());

      expect(controller.state.score, 120);
      expect(controller.difficulty, Difficulty.hard);
    });

    test('is what a bare start() still means', () async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(savedFourByFour(score: 77));
      final GameController controller = controllerWith(savedGameStore: saved);

      await controller.start();

      expect(controller.state.score, 77);
    });
  });

  group('GameStart.fresh', () {
    test('deals the asked-for size and level, ignoring the saved game',
        () async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(savedFourByFour());
      final GameController controller = controllerWith(savedGameStore: saved);

      await controller.start(const GameStart.fresh(
        boardSize: 6,
        difficulty: Difficulty.easy,
      ));

      expect(controller.boardSize, 6);
      expect(controller.state.board.size, 6);
      expect(controller.difficulty, Difficulty.easy);
      expect(controller.state.score, 0);
    });

    test('overwrites the saved game, so Continue does not offer the old one',
        () async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(savedFourByFour());
      final GameController controller = controllerWith(savedGameStore: saved);

      await controller.start(const GameStart.fresh(
        boardSize: 5,
        difficulty: Difficulty.classic,
      ));

      final SavedGame? stored = await saved.load();
      expect(stored, isNotNull);
      expect(stored!.board.size, 5);
      expect(stored.score, 0);
    });

    test('remembers the level, so the home screen opens on it next time',
        () async {
      final InMemoryDifficultyStore levels = InMemoryDifficultyStore();
      final GameController controller = controllerWith(difficultyStore: levels);

      await controller.start(const GameStart.fresh(
        boardSize: 4,
        difficulty: Difficulty.chaos,
      ));

      expect(await levels.load(), Difficulty.chaos);
    });

    test('loads the record kept for that size and level', () async {
      final InMemoryBestScoreStore records = InMemoryBestScoreStore();
      await records.save(6, Difficulty.easy, 4321);
      final GameController controller = controllerWith(bestScoreStore: records);

      await controller.start(const GameStart.fresh(
        boardSize: 6,
        difficulty: Difficulty.easy,
      ));

      expect(controller.state.bestScore, 4321);
    });

    test('refuses a board size the game does not offer', () async {
      final GameController controller = controllerWith();

      expect(
        () => controller.start(const GameStart.fresh(
          boardSize: 7,
          difficulty: Difficulty.classic,
        )),
        throwsArgumentError,
      );
    });
  });

  group('GameStart.daily', () {
    test('starts the challenge of the day it is given', () async {
      final GameController controller = controllerWith();

      await controller.start(GameStart.daily(DateTime(2026, 12, 20)));

      expect(controller.isPlayingDaily, isTrue);
      expect(controller.dailyChallenge!.key, '2026-12-20');
      expect(controller.boardSize, DailyChallenge.boardSize);
      expect(controller.difficulty, DailyChallenge.difficulty);
    });

    test('leaves the saved free game untouched', () async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(savedFourByFour(score: 999));
      final GameController controller = controllerWith(savedGameStore: saved);

      await controller.start(GameStart.daily(DateTime(2026, 12, 20)));

      expect((await saved.load())!.score, 999);
    });
  });
}
