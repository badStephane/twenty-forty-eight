import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/sound_effect.dart';
import 'package:twenty_forty_eight/game/sound_player.dart';
import 'package:twenty_forty_eight/game/sound_preference_store.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

/// Records what it was asked to play, instead of making any noise.
class _RecordingSoundPlayer implements SoundPlayer {
  final List<SoundEffect> played = <SoundEffect>[];

  @override
  void play(SoundEffect effect) => played.add(effect);

  @override
  Future<void> dispose() async {}
}

/// A player that throws, to check a broken audio stack cannot stop the game.
class _FailingSoundPlayer implements SoundPlayer {
  @override
  void play(SoundEffect effect) => throw Exception('no audio device');

  @override
  Future<void> dispose() async {}
}

const List<int> emptyRow = <int>[0, 0, 0, 0];

GameController buildController({
  required SoundPlayer player,
  Board? initialBoard,
  SoundPreferenceStore? soundStore,
}) {
  return GameController(
    spawner: TileSpawner(random: Random(1)),
    bestScoreStore: InMemoryBestScoreStore(),
    soundPlayer: player,
    soundPreferenceStore: soundStore ?? InMemorySoundPreferenceStore(),
    initialBoard: initialBoard,
  );
}

void main() {
  group('Sound on a move', () {
    test('ticks when tiles slide but nothing merges', () {
      final _RecordingSoundPlayer player = _RecordingSoundPlayer();
      final GameController controller = buildController(
        player: player,
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 0, 0, 4],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      expect(player.played, <SoundEffect>[SoundEffect.move]);
    });

    test('plays the merge sound instead of the tick when tiles merge', () {
      final _RecordingSoundPlayer player = _RecordingSoundPlayer();
      final GameController controller = buildController(
        player: player,
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      // One sound, not two: a tick under the merge would only muddy it.
      expect(player.played, <SoundEffect>[SoundEffect.merge]);
    });

    test('stays silent on a swipe that changes nothing', () {
      final _RecordingSoundPlayer player = _RecordingSoundPlayer();
      final GameController controller = buildController(
        player: player,
        initialBoard: Board.fromValues(<List<int>>[
          <int>[0, 0, 0, 2],
          <int>[0, 0, 0, 4],
          <int>[0, 0, 0, 2],
          <int>[0, 0, 0, 4],
        ]),
      );

      controller.move(Direction.right);

      expect(player.played, isEmpty);
    });

    test('plays only the game-over sound on the move that ends the game', () {
      final _RecordingSoundPlayer player = _RecordingSoundPlayer();
      // One free cell, and it is dead whichever value spawns there: its
      // neighbours end up 16 and 8, so neither a 2 nor a 4 can combine.
      final GameController controller = buildController(
        player: player,
        initialBoard: Board.fromValues(<List<int>>[
          <int>[4, 2, 4, 2],
          <int>[2, 4, 2, 4],
          <int>[16, 2, 4, 2],
          <int>[8, 2, 4, 0],
        ]),
      );

      controller.move(Direction.right);

      expect(controller.state.isGameOver, isTrue);
      expect(player.played, <SoundEffect>[SoundEffect.gameOver]);
    });
  });

  group('Muting', () {
    test('plays nothing while sound is off', () async {
      final _RecordingSoundPlayer player = _RecordingSoundPlayer();
      final GameController controller = buildController(
        player: player,
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      await controller.toggleSound();
      controller.move(Direction.left);

      expect(controller.isSoundOn, isFalse);
      expect(player.played, isEmpty);
    });

    test('is on by default', () {
      final GameController controller =
          buildController(player: _RecordingSoundPlayer());

      expect(controller.isSoundOn, isTrue);
    });

    test('writes the choice out so it survives a restart', () async {
      final InMemorySoundPreferenceStore store = InMemorySoundPreferenceStore();
      final GameController controller = buildController(
        player: _RecordingSoundPlayer(),
        soundStore: store,
      );

      await controller.toggleSound();

      expect(await store.load(), isFalse);
    });

    test('adopts the stored choice at startup', () async {
      final GameController controller = buildController(
        player: _RecordingSoundPlayer(),
        soundStore: InMemorySoundPreferenceStore(isSoundOn: false),
      );

      await controller.loadSoundPreference();

      expect(controller.isSoundOn, isFalse);
    });
  });

  group('Audio failures', () {
    test('a throwing player does not break the move', () {
      final GameController controller = buildController(
        player: _FailingSoundPlayer(),
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      expect(() => controller.move(Direction.left), returnsNormally);
      expect(controller.state.score, 4);
    });
  });
}
