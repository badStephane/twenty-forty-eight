import 'board.dart';

/// Where a game currently stands.
enum GameStatus {
  /// Moves remain.
  playing,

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
  });

  final Board board;
  final int score;
  final int bestScore;
  final GameStatus status;

  bool get isGameOver => status == GameStatus.gameOver;

  GameState copyWith({
    Board? board,
    int? score,
    int? bestScore,
    GameStatus? status,
  }) {
    return GameState(
      board: board ?? this.board,
      score: score ?? this.score,
      bestScore: bestScore ?? this.bestScore,
      status: status ?? this.status,
    );
  }
}
