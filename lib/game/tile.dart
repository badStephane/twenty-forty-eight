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
}
