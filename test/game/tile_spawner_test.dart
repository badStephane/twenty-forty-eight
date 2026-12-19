import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/tile.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

void main() {
  group('TileSpawner.spawn', () {
    test('adds exactly one tile to an empty cell', () {
      final TileSpawner spawner = TileSpawner(random: Random(1));
      final Board board = Board.empty(4);

      final Board next = spawner.spawn(board);

      expect(next.emptyIndices.length, 15);
    });

    test('only ever spawns a 2 or a 4', () {
      final TileSpawner spawner = TileSpawner(random: Random(7));
      Board board = Board.empty(4);

      for (int i = 0; i < 16; i++) {
        board = spawner.spawn(board);
      }

      final Set<int> values =
          board.cells.whereType<Tile>().map((Tile tile) => tile.value).toSet();
      expect(values.difference(<int>{2, 4}), isEmpty);
    });

    test('gives every spawned tile a unique id', () {
      final TileSpawner spawner = TileSpawner(random: Random(3));
      Board board = Board.empty(4);

      for (int i = 0; i < 16; i++) {
        board = spawner.spawn(board);
      }

      final List<int> ids =
          board.cells.whereType<Tile>().map((Tile tile) => tile.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('throws instead of silently doing nothing when the board is full', () {
      final TileSpawner spawner = TileSpawner(random: Random(1));
      final Board full = Board.fromValues(<List<int>>[
        <int>[2, 4],
        <int>[4, 2],
      ]);

      expect(() => spawner.spawn(full), throwsStateError);
    });

    test('is deterministic for a given seed', () {
      final Board first = TileSpawner(random: Random(42)).spawn(Board.empty(4));
      final Board second =
          TileSpawner(random: Random(42)).spawn(Board.empty(4));

      expect(first.toValues(), second.toValues());
    });
  });

  group('TileSpawner.initialBoard', () {
    test('starts with 3 or 4 tiles as the spec requires', () {
      for (int seed = 0; seed < 25; seed++) {
        final Board board = TileSpawner(random: Random(seed)).initialBoard(4);

        final int tileCount = 16 - board.emptyIndices.length;
        expect(
          tileCount,
          anyOf(TileSpawner.minStartingTiles, TileSpawner.maxStartingTiles),
          reason: 'seed $seed produced $tileCount tiles',
        );
      }
    });

    test('leaves a legal move available on a fresh board', () {
      final Board board = TileSpawner(random: Random(5)).initialBoard(4);

      expect(board.hasMove, isTrue);
    });
  });
}
