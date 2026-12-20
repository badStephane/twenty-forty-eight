import 'direction.dart';
import 'move_result.dart';
import 'tile.dart';

/// An immutable square grid of tiles.
///
/// Cells are stored row-major: index `row * size + col`. A `null` cell is
/// empty. Every operation returns a new [Board]; none mutates this one.
class Board {
  Board._(this.size, List<Tile?> cells)
      : _cells = List<Tile?>.unmodifiable(cells);

  /// An empty board of [size] x [size] cells.
  factory Board.empty(int size) {
    if (size < 2) {
      throw ArgumentError.value(size, 'size', 'Board must be at least 2x2');
    }
    return Board._(size, List<Tile?>.filled(size * size, null));
  }

  /// Builds a board from tile values, `0` meaning an empty cell.
  ///
  /// Ids are assigned sequentially. Intended for tests and for restoring a
  /// saved game, not for gameplay.
  factory Board.fromValues(List<List<int>> rows, {TileIdGenerator? ids}) {
    final int size = rows.length;
    if (rows.any((List<int> row) => row.length != size)) {
      throw ArgumentError.value(rows, 'rows', 'Board must be square');
    }
    final TileIdGenerator generator = ids ?? TileIdGenerator();
    final List<Tile?> cells = <Tile?>[];
    for (final List<int> row in rows) {
      for (final int value in row) {
        cells.add(value == 0 ? null : Tile(id: generator.next(), value: value));
      }
    }
    return Board._(size, cells);
  }

  final int size;
  final List<Tile?> _cells;

  List<Tile?> get cells => _cells;

  int indexOf(int row, int col) => row * size + col;

  Tile? at(int row, int col) => _cells[indexOf(row, col)];

  Tile? atIndex(int index) => _cells[index];

  /// Indices of every empty cell.
  /// A board from tiles that already carry their ids, or null when the
  /// cells do not describe a square board of [size].
  ///
  /// Returns null rather than throwing because its only caller is restoring
  /// from storage, where bad data is expected rather than exceptional.
  static Board? tryFromCells(int size, List<Tile?> cells) {
    if (size < 2 || cells.length != size * size) return null;
    return Board._(size, List<Tile?>.unmodifiable(cells));
  }

  /// The largest tile value on the board, or 0 when it is empty.
  int get highestValue => cells.fold<int>(
        0,
        (int highest, Tile? tile) =>
            tile == null || tile.value <= highest ? highest : tile.value,
      );

  /// The largest id on the board, or -1 when there are no tiles.
  int get highestTileId => cells.fold<int>(
        -1,
        (int highest, Tile? tile) =>
            tile == null || tile.id <= highest ? highest : tile.id,
      );

  List<int> get emptyIndices => <int>[
        for (int i = 0; i < _cells.length; i++)
          if (_cells[i] == null) i,
      ];

  bool get isFull => !_cells.contains(null);

  /// Tile values with `0` for empty cells. Convenience for tests and display.
  List<List<int>> toValues() => <List<int>>[
        for (int row = 0; row < size; row++)
          <int>[
            for (int col = 0; col < size; col++) at(row, col)?.value ?? 0,
          ],
      ];

  /// A copy with [tile] placed at [index].
  Board withTileAt(int index, Tile tile) {
    final List<Tile?> next = List<Tile?>.of(_cells);
    next[index] = tile;
    return Board._(size, next);
  }

  /// Whether any legal move remains.
  ///
  /// True when a cell is empty, or when two orthogonally adjacent tiles share a
  /// value. The game is over when this is false.
  bool get hasMove {
    if (!isFull) return true;
    for (int row = 0; row < size; row++) {
      for (int col = 0; col < size; col++) {
        final int value = at(row, col)!.value;
        if (col + 1 < size && at(row, col + 1)!.value == value) return true;
        if (row + 1 < size && at(row + 1, col)!.value == value) return true;
      }
    }
    return false;
  }

  /// Applies one swipe.
  ///
  /// Each line is collapsed toward [direction]: tiles slide as far as they can,
  /// and a pair of equal tiles merges into one of double value. A tile produced
  /// by a merge cannot merge again in the same move.
  MoveResult move(Direction direction) {
    final List<Tile?> next = List<Tile?>.filled(_cells.length, null);
    final List<TileMovement> movements = <TileMovement>[];
    int gained = 0;

    for (final List<int> line in _lines(direction)) {
      gained += _collapseLine(line, next, movements);
    }

    final MoveResult result = MoveResult(
      board: Board._(size, next),
      gainedScore: gained,
      movements: movements,
    );
    // A no-op swipe must leave the board untouched, identity included.
    return result.hasChanged
        ? result
        : MoveResult(board: this, gainedScore: 0, movements: movements);
  }

  /// Cell indices grouped into lines, each ordered from the edge the tiles
  /// travel toward, inward.
  List<List<int>> _lines(Direction direction) {
    final List<List<int>> lines = <List<int>>[];
    for (int i = 0; i < size; i++) {
      final List<int> line = <int>[
        for (int j = 0; j < size; j++)
          switch (direction) {
            Direction.left || Direction.right => indexOf(i, j),
            Direction.up || Direction.down => indexOf(j, i),
          },
      ];
      final bool reversed =
          direction == Direction.right || direction == Direction.down;
      lines.add(reversed ? line.reversed.toList() : line);
    }
    return lines;
  }

  /// Collapses one line into [target], recording movements. Returns the score
  /// gained from merges in this line.
  int _collapseLine(
    List<int> line,
    List<Tile?> target,
    List<TileMovement> movements,
  ) {
    final List<_PackedTile> packed = <_PackedTile>[
      for (final int index in line)
        if (_cells[index] != null) _PackedTile(_cells[index]!, index),
    ];

    int gained = 0;
    int placed = 0;
    int i = 0;

    while (i < packed.length) {
      final _PackedTile current = packed[i];
      final int destination = line[placed];
      final bool merges = i + 1 < packed.length &&
          packed[i + 1].tile.value == current.tile.value;

      if (merges) {
        final _PackedTile absorbed = packed[i + 1];
        final Tile merged = current.tile.doubled();
        target[destination] = merged;
        gained += merged.value;
        movements.add(TileMovement(
          tileId: current.tile.id,
          value: current.tile.value,
          from: current.from,
          to: destination,
          isMerged: true,
        ));
        movements.add(TileMovement(
          tileId: absorbed.tile.id,
          value: absorbed.tile.value,
          from: absorbed.from,
          to: destination,
          isAbsorbed: true,
        ));
        i += 2;
      } else {
        target[destination] = current.tile;
        movements.add(TileMovement(
          tileId: current.tile.id,
          value: current.tile.value,
          from: current.from,
          to: destination,
        ));
        i += 1;
      }
      placed++;
    }
    return gained;
  }
}

/// A tile paired with the cell it started the move in.
class _PackedTile {
  const _PackedTile(this.tile, this.from);

  final Tile tile;
  final int from;
}
