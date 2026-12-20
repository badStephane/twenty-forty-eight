import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/haptics.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/game/sound_effect.dart';
import 'package:twenty_forty_eight/game/sound_player.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

class _RecordingPlayer implements SoundPlayer {
  final List<SoundEffect> played = <SoundEffect>[];

  @override
  void play(SoundEffect effect) => played.add(effect);

  @override
  Future<void> dispose() async {}
}

class _RecordingHaptics implements Haptics {
  final List<String> felt = <String>[];

  @override
  void merge() => felt.add('merge');

  @override
  void blocked() => felt.add('blocked');

  @override
  void milestone() => felt.add('milestone');

  @override
  void win() => felt.add('win');

  @override
  void gameOver() => felt.add('gameOver');
}

const List<int> emptyRow = <int>[0, 0, 0, 0];

/// Two 64s side by side: one swipe left builds the first 128.
Board twoSixtyFours() => Board.fromValues(<List<int>>[
      <int>[64, 64, 0, 0],
      emptyRow,
      emptyRow,
      emptyRow,
    ]);

GameController buildController({
  Board? initialBoard,
  SoundPlayer? soundPlayer,
  Haptics? haptics,
  SavedGameStore? savedGameStore,
}) =>
    GameController(
      spawner: TileSpawner(random: Random(7)),
      bestScoreStore: InMemoryBestScoreStore(),
      savedGameStore: savedGameStore ?? InMemorySavedGameStore(),
      soundPlayer: soundPlayer ?? const SilentSoundPlayer(),
      haptics: haptics ?? const SilentHaptics(),
      initialBoard: initialBoard,
    );

void main() {
  group('The next goal', () {
    test('is the double of the best tile in play', () {
      final GameController controller =
          buildController(initialBoard: twoSixtyFours());

      expect(controller.highestTile, 64);
      expect(controller.nextGoal, 128);
    });

    test('moves up as soon as the goal is met', () {
      final GameController controller =
          buildController(initialBoard: twoSixtyFours());

      controller.move(Direction.left);

      expect(controller.highestTile, 128);
      expect(controller.nextGoal, 256);
    });
  });

  group('Reaching a milestone', () {
    test('is announced once, by the move that earned it', () {
      final GameController controller =
          buildController(initialBoard: twoSixtyFours());
      expect(controller.milestoneJustReached, isNull);

      controller.move(Direction.left);
      expect(controller.milestoneJustReached, 128);

      // Any later move clears it, so the celebration cannot replay.
      controller.move(Direction.down);
      expect(controller.milestoneJustReached, isNull);
    });

    test('sounds and feels unlike an ordinary merge', () {
      final _RecordingPlayer player = _RecordingPlayer();
      final _RecordingHaptics haptics = _RecordingHaptics();
      final GameController controller = buildController(
        initialBoard: twoSixtyFours(),
        soundPlayer: player,
        haptics: haptics,
      );

      controller.move(Direction.left);

      expect(player.played, <SoundEffect>[SoundEffect.milestone]);
      expect(haptics.felt, <String>['milestone']);
    });

    test('leaves a merge that breaks no record sounding ordinary', () {
      final _RecordingPlayer player = _RecordingPlayer();
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          <int>[256, 0, 0, 0],
          emptyRow,
          emptyRow,
        ]),
        soundPlayer: player,
      );

      controller.move(Direction.left);

      expect(controller.milestoneJustReached, isNull);
      expect(player.played, <SoundEffect>[SoundEffect.merge]);
    });

    test('says nothing below the floor', () {
      final _RecordingPlayer player = _RecordingPlayer();
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[32, 32, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
        soundPlayer: player,
      );

      controller.move(Direction.left);

      expect(controller.highestTile, 64);
      expect(controller.milestoneJustReached, isNull);
      expect(player.played, <SoundEffect>[SoundEffect.merge]);
    });

    test('leaves the win to the win, rather than doubling up on it', () {
      final _RecordingPlayer player = _RecordingPlayer();
      final _RecordingHaptics haptics = _RecordingHaptics();
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[1024, 1024, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
        soundPlayer: player,
        haptics: haptics,
      );

      controller.move(Direction.left);

      expect(controller.state.isWon, isTrue);
      expect(controller.milestoneJustReached, isNull,
          reason: 'the overlay is the celebration at 2048');
      expect(haptics.felt, <String>['win']);
    });

    test('celebrates again past the winning tile', () {
      // The long way round on purpose: the game has to have actually been
      // won and carried on, which is the only way hasWon is ever set.
      final GameController controller = buildController(
        initialBoard: Board.fromValues(<List<int>>[
          <int>[1024, 1024, 0, 2048],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);
      expect(controller.state.isWon, isTrue);
      expect(controller.milestoneJustReached, isNull);
      controller.continuePlaying();

      controller.move(Direction.left);

      expect(controller.highestTile, 4096);
      expect(controller.milestoneJustReached, 4096);
    });

    test('leaves the ending to speak when the record also loses the game', () {
      final _RecordingPlayer player = _RecordingPlayer();
      final GameController controller = buildController(
        // The two 64s merge and free exactly one cell, at the end of the
        // top row. Its neighbours are an 8 and a 16, so neither a 2 nor a
        // 4 can land there and reopen the board: the best-ever tile and
        // the last legal move arrive on the same swipe.
        initialBoard: Board.fromValues(<List<int>>[
          <int>[64, 64, 16, 8],
          <int>[8, 4, 2, 16],
          <int>[2, 8, 4, 2],
          <int>[4, 2, 8, 4],
        ]),
        soundPlayer: player,
      );

      controller.move(Direction.left);

      expect(controller.state.isGameOver, isTrue);
      expect(controller.highestTile, 128);
      expect(controller.milestoneJustReached, isNull);
      expect(player.played, <SoundEffect>[SoundEffect.gameOver]);
    });

    test('is forgotten by an undo', () {
      final GameController controller =
          buildController(initialBoard: twoSixtyFours());
      controller.move(Direction.left);
      expect(controller.milestoneJustReached, 128);

      controller.undo();

      expect(controller.milestoneJustReached, isNull);
      expect(controller.highestTile, 64);
    });

    test('is forgotten by a fresh deal', () {
      final GameController controller =
          buildController(initialBoard: twoSixtyFours());
      controller.move(Direction.left);

      controller.restart();

      expect(controller.milestoneJustReached, isNull);
    });

    test('does not fire for a record that was merely restored', () async {
      final InMemorySavedGameStore saves = InMemorySavedGameStore();
      await saves.save(SavedGame(
        board: Board.fromValues(<List<int>>[
          <int>[512, 0, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
        score: 9000,
      ));
      final GameController controller = buildController(savedGameStore: saves);

      await controller.start();

      expect(controller.highestTile, 512);
      expect(controller.nextGoal, 1024);
      expect(controller.milestoneJustReached, isNull,
          reason: 'it was earned in an earlier sitting');
    });
  });
}
