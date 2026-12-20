import 'dart:math';

import 'board.dart';
import 'difficulty.dart';
import 'tile.dart';

/// Places new tiles on the board.
///
/// [random] is injectable so tests can seed it and stay deterministic.
class TileSpawner {
  TileSpawner({
    Random? random,
    TileIdGenerator? ids,
    this.difficulty = Difficulty.classic,
  })  : _random = random ?? Random(),
        _ids = ids ?? TileIdGenerator();

  static const int minStartingTiles = 3;
  static const int maxStartingTiles = 4;

  final Difficulty difficulty;

  final Random _random;
  final TileIdGenerator _ids;

  TileIdGenerator get ids => _ids;

  /// The same spawner at a different difficulty.
  ///
  /// Shares the id generator and the random source rather than starting
  /// fresh ones: restarting the generator would let new tiles reuse ids that
  /// are still on screen.
  TileSpawner withDifficulty(Difficulty difficulty) => TileSpawner(
        random: _random,
        ids: _ids,
        difficulty: difficulty,
      );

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

  /// Draws a tile value from the current difficulty's weights.
  ///
  /// Walks the cumulative distribution, so adding a value to a level needs no
  /// change here. Falls back to the first value only to absorb the rounding
  /// error a sum of doubles can leave just short of 1.
  int _drawValue() {
    final double roll = _random.nextDouble();
    double cumulative = 0;
    for (final MapEntry<int, double> entry in difficulty.spawnWeights.entries) {
      cumulative += entry.value;
      if (roll < cumulative) return entry.key;
    }
    return difficulty.spawnWeights.keys.first;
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
    return board.withTileAt(index, Tile(id: _ids.next(), value: _drawValue()));
  }
}
