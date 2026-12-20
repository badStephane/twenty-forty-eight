import 'board.dart';

/// Where a game currently stands.
enum GameStatus {
  /// Moves remain.
  playing,

  /// The target tile has just been built. Not an end: the player may carry
  /// on from here, so this status is shown once and then dismissed.
  won,

  /// No legal move is left: the grid is full and no neighbours match.
  gameOver,
}

/// An immutable snapshot of a game.
///
/// Everything the UI needs to paint a frame, and nothing it does not.
class GameState {
  const GameState({
    required this.board,
    required this.score,
    required this.bestScore,
    required this.status,
    this.hasWon = false,
  });

  final Board board;
  final int score;
  final int bestScore;
  final GameStatus status;

  /// Whether the target tile was built at any point this game.
  ///
  /// Separate from [status], which the player dismisses to carry on playing.
  /// Having won is a fact about the game; being *shown* the win is a moment.
  final bool hasWon;

  bool get isGameOver => status == GameStatus.gameOver;

  bool get isWon => status == GameStatus.won;

  GameState copyWith({
    Board? board,
    int? score,
    int? bestScore,
    GameStatus? status,
    bool? hasWon,
  }) {
    return GameState(
      board: board ?? this.board,
      score: score ?? this.score,
      bestScore: bestScore ?? this.bestScore,
      status: status ?? this.status,
      hasWon: hasWon ?? this.hasWon,
    );
  }
}
