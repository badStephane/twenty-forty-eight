import 'dart:math';

import 'board.dart';
import 'tile.dart';

/// Places new tiles on the board.
///
/// [random] is injectable so tests can seed it and stay deterministic.
class TileSpawner {
  TileSpawner({Random? random, TileIdGenerator? ids})
      : _random = random ?? Random(),
        _ids = ids ?? TileIdGenerator();

  /// Chance that a spawned tile is a 4 rather than a 2.
  static const double fourProbability = 0.1;

  static const int minStartingTiles = 3;
  static const int maxStartingTiles = 4;

  final Random _random;
  final TileIdGenerator _ids;

  TileIdGenerator get ids => _ids;

  /// A fresh board with 3 or 4 tiles, as the spec requires.
  Board initialBoard(int size) {
    final int count = minStartingTiles +
        _random.nextInt(maxStartingTiles - minStartingTiles + 1);
    Board board = Board.empty(size);
    for (int i = 0; i < count; i++) {
      board = spawn(board);
    }
    return board;
  }

  /// A copy of [board] with one new tile in a random empty cell.
  ///
  /// Throws [StateError] when the board is full. Callers spawn only after a
  /// move that changed the board, which always leaves at least one empty cell,
  /// so a full board here means a bug upstream rather than a lost game.
  Board spawn(Board board) {
    final List<int> empty = board.emptyIndices;
    if (empty.isEmpty) {
      throw StateError('Cannot spawn a tile: the board is full');
    }
    final int index = empty[_random.nextInt(empty.length)];
    final int value = _random.nextDouble() < fourProbability ? 4 : 2;
    return board.withTileAt(index, Tile(id: _ids.next(), value: value));
  }
}
