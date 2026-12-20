import 'board.dart';
import 'difficulty.dart';
import 'tile.dart';

/// A game in progress, in a form that can be written to storage.
///
/// Tile **ids** are kept, not just values. They are what the board view
/// animates by, and a resumed game whose ids collided with freshly spawned
/// ones would animate the wrong tiles.
///
/// The best score is not here: it is already persisted on its own, keyed by
/// board size and level, and duplicating it would invite the two to disagree.
class SavedGame {
  const SavedGame({
    required this.board,
    required this.score,
    this.difficulty = Difficulty.classic,
    this.hasWon = false,
  });

  final Board board;
  final int score;
  final Difficulty difficulty;
  final bool hasWon;

  Map<String, Object?> toMap() => <String, Object?>{
        'version': _version,
        'size': board.size,
        'score': score,
        'difficulty': difficulty.name,
        'hasWon': hasWon,
        'cells': <Object?>[
          for (final Tile? tile in board.cells)
            if (tile == null)
              null
            else
              <String, Object?>{'id': tile.id, 'value': tile.value},
        ],
      };

  /// Current shape of [toMap]. Bump it when the shape changes so that
  /// [fromMap] can reject a save it cannot read instead of misreading it.
  static const int _version = 1;

  /// Rebuilds a game from storage, or returns null if the data cannot be
  /// trusted.
  ///
  /// Storage is outside the program: a value here may be missing, of the
  /// wrong type, or left by an older build. Every field is therefore checked,
  /// and anything unexpected discards the whole save. Losing one game in
  /// progress is a far smaller cost than starting into an impossible board,
  /// so this never throws and never half-restores.
  static SavedGame? fromMap(Map<String, Object?> map) {
    if (map['version'] is! int || map['version'] != _version) return null;

    final Object? rawScore = map['score'];
    if (rawScore is! int || rawScore < 0) return null;

    final Object? rawSize = map['size'];
    if (rawSize is! int || rawSize < 2) return null;

    final Object? rawCells = map['cells'];
    if (rawCells is! List || rawCells.length != rawSize * rawSize) return null;

    final Difficulty? difficulty = _difficultyNamed(map['difficulty']);
    if (difficulty == null) return null;

    final Object? rawWon = map['hasWon'];
    if (rawWon is! bool) return null;

    final List<Tile?> cells = <Tile?>[];
    final Set<int> seenIds = <int>{};
    for (final Object? rawCell in rawCells) {
      if (rawCell == null) {
        cells.add(null);
        continue;
      }
      if (rawCell is! Map) return null;
      final Object? id = rawCell['id'];
      final Object? value = rawCell['value'];
      if (id is! int || id < 0 || !seenIds.add(id)) return null;
      if (value is! int || !_isTileValue(value)) return null;
      cells.add(Tile(id: id, value: value));
    }

    final Board? board = Board.tryFromCells(rawSize, cells);
    if (board == null) return null;

    return SavedGame(
      board: board,
      score: rawScore,
      difficulty: difficulty,
      hasWon: rawWon,
    );
  }

  static Difficulty? _difficultyNamed(Object? name) {
    for (final Difficulty difficulty in Difficulty.values) {
      if (difficulty.name == name) return difficulty;
    }
    return null;
  }

  /// A tile is a power of two, at least 2. Rules out 0, 3, and negatives.
  static bool _isTileValue(int value) =>
      value >= 2 && (value & (value - 1)) == 0;
}
