import 'board.dart';

/// Where one tile travelled during a single move.
///
/// Produced so Sprint 4 can animate the move. [from] and [to] are row-major
/// cell indices on the board.
class TileMovement {
  const TileMovement({
    required this.tileId,
    required this.value,
    required this.from,
    required this.to,
    this.isMerged = false,
    this.isAbsorbed = false,
  });

  final int tileId;

  /// The tile's value *before* the move.
  ///
  /// The view draws the tile sliding with this value and only shows the
  /// doubled one once it has arrived, which is what makes a merge read as two
  /// tiles meeting rather than one number changing in mid-air.
  final int value;

  final int from;
  final int to;

  /// This tile survived a merge and doubled in value.
  final bool isMerged;

  /// This tile slid onto another one and disappeared into it.
  final bool isAbsorbed;

  bool get hasMoved => from != to;

  @override
  String toString() =>
      'TileMovement(tile: $tileId, $from -> $to, merged: $isMerged, '
      'absorbed: $isAbsorbed)';
}

/// The outcome of applying one swipe to a board.
class MoveResult {
  const MoveResult({
    required this.board,
    required this.gainedScore,
    required this.movements,
  });

  /// The board after the move. Identical to the previous one when [hasChanged]
  /// is false.
  final Board board;

  /// Sum of the values of the tiles created by merges in this move.
  final int gainedScore;

  final List<TileMovement> movements;

  /// Whether anything actually happened.
  ///
  /// A swipe that changes nothing is not a move: the caller must not spawn a
  /// new tile and must not count it.
  bool get hasChanged =>
      movements.any((TileMovement m) => m.hasMoved || m.isMerged);
}
