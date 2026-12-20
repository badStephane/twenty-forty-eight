/// A single numbered tile.
///
/// Immutable: a move never mutates a tile, it produces new ones. The [id] is
/// stable across moves so the UI can animate a tile from its old cell to its
/// new one instead of repainting the whole board.
class Tile {
  const Tile({required this.id, required this.value});

  final int id;
  final int value;

  /// The tile that results from merging this tile with an equal one.
  Tile doubled() => Tile(id: id, value: value * 2);

  @override
  String toString() => 'Tile(id: $id, value: $value)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Tile && other.id == id && other.value == value;

  @override
  int get hashCode => Object.hash(id, value);
}

/// Hands out unique tile ids.
///
/// Deliberately the one piece of mutable state in `lib/game/`: ids must be
/// unique across a whole game, which a pure function cannot provide. Owned by
/// the game controller and passed in, so tests stay deterministic.
class TileIdGenerator {
  int _next = 0;

  int next() => _next++;

  /// Guarantees every future id is greater than [id].
  ///
  /// A board built by [Board.fromValues] numbers its tiles from a generator
  /// of its own. Handing that board to a controller whose spawner has a
  /// different generator would otherwise let a new tile reuse an id already
  /// on the board — two tiles claiming to be the same one, which breaks the
  /// animation that id exists to support.
  void reserveAbove(int id) {
    if (id >= _next) _next = id + 1;
  }
}
