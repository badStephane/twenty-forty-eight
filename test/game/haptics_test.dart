import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/haptics.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

/// Records the buzzes it was asked for, instead of shaking anything.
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

/// Haptics that throw, to check a device without a motor stays playable.
class _FailingHaptics implements Haptics {
  @override
  void merge() => throw Exception('no motor');

  @override
  void blocked() => throw Exception('no motor');

  @override
  void milestone() => throw Exception('no motor');

  @override
  void win() => throw Exception('no motor');

  @override
  void gameOver() => throw Exception('no motor');
}

const List<int> emptyRow = <int>[0, 0, 0, 0];

GameController buildController({
  required Haptics haptics,
  Board? initialBoard,
}) {
  return GameController(
    spawner: TileSpawner(random: Random(1)),
    bestScoreStore: InMemoryBestScoreStore(),
    haptics: haptics,
    initialBoard: initialBoard,
  );
}

void main() {
  test('a merge is felt', () {
    final _RecordingHaptics haptics = _RecordingHaptics();
    final GameController controller = buildController(
      haptics: haptics,
      initialBoard: Board.fromValues(<List<int>>[
        <int>[2, 2, 0, 0],
        emptyRow,
        emptyRow,
        emptyRow,
      ]),
    );

    controller.move(Direction.left);

    expect(haptics.felt, <String>['merge']);
  });

  test('a plain slide is not: every swipe buzzing would be noise', () {
    final _RecordingHaptics haptics = _RecordingHaptics();
    final GameController controller = buildController(
      haptics: haptics,
      initialBoard: Board.fromValues(<List<int>>[
        <int>[2, 0, 0, 4],
        emptyRow,
        emptyRow,
        emptyRow,
      ]),
    );

    controller.move(Direction.left);

    expect(haptics.felt, isEmpty);
  });

  test('a swipe into a wall is felt, since nothing else reports it', () {
    final _RecordingHaptics haptics = _RecordingHaptics();
    final GameController controller = buildController(
      haptics: haptics,
      initialBoard: Board.fromValues(<List<int>>[
        <int>[0, 0, 0, 2],
        <int>[0, 0, 0, 4],
        <int>[0, 0, 0, 2],
        <int>[0, 0, 0, 4],
      ]),
    );

    controller.move(Direction.right);

    expect(haptics.felt, <String>['blocked']);
  });

  test('a win is felt, and only as a win', () {
    final _RecordingHaptics haptics = _RecordingHaptics();
    final GameController controller = buildController(
      haptics: haptics,
      initialBoard: Board.fromValues(<List<int>>[
        <int>[1024, 1024, 0, 0],
        emptyRow,
        emptyRow,
        emptyRow,
      ]),
    );

    controller.move(Direction.left);

    expect(haptics.felt, <String>['win']);
  });

  test('a broken motor does not cost a move', () {
    final GameController controller = buildController(
      haptics: _FailingHaptics(),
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
}
