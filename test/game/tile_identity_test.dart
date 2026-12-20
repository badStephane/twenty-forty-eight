import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/tile.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

List<int> idsOn(Board board) => <int>[
      for (final Tile? tile in board.cells)
        if (tile != null) tile.id,
    ];

void main() {
  const List<int> emptyRow = <int>[0, 0, 0, 0];

  group('Tile ids', () {
    test('stay unique after spawning onto a supplied opening board', () {
      // Board.fromValues numbers its tiles from its own generator, and so
      // does the spawner. Without the controller reconciling the two, the
      // first spawned tile reuses id 0 and the UI finds two tiles claiming
      // to be the same one.
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(1)),
        bestScoreStore: InMemoryBestScoreStore(),
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 0, 0, 4],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      controller.move(Direction.left);

      final List<int> ids = idsOn(controller.state.board);
      expect(ids.toSet(), hasLength(ids.length), reason: 'ids: $ids');
    });

    test('stay unique across many moves', () {
      final GameController controller = GameController(
        spawner: TileSpawner(random: Random(7)),
        bestScoreStore: InMemoryBestScoreStore(),
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 4, 2, 4],
          emptyRow,
          emptyRow,
          emptyRow,
        ]),
      );

      const List<Direction> cycle = <Direction>[
        Direction.left,
        Direction.up,
        Direction.right,
        Direction.down,
      ];
      for (int i = 0; i < 40; i++) {
        controller.move(cycle[i % cycle.length]);
        final List<int> ids = idsOn(controller.state.board);
        expect(ids.toSet(), hasLength(ids.length),
            reason: 'after move $i, ids: $ids');
      }
    });
  });

  group('TileIdGenerator', () {
    test('never hands out an id at or below one already reserved', () {
      final TileIdGenerator generator = TileIdGenerator();

      generator.reserveAbove(5);

      expect(generator.next(), 6);
    });

    test('is not pushed backwards by a lower reservation', () {
      final TileIdGenerator generator = TileIdGenerator();
      generator.next(); // 0
      generator.next(); // 1

      generator.reserveAbove(0);

      expect(generator.next(), 2);
    });
  });
}
