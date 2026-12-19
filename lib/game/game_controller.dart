import 'package:flutter/foundation.dart';

import 'best_score_store.dart';
import 'board.dart';
import 'direction.dart';
import 'game_state.dart';
import 'move_result.dart';
import 'tile_spawner.dart';

/// Drives one game: applies swipes, keeps the score, ends and restarts play.
///
/// Holds the only mutable game state in the app. The board itself stays
/// immutable — each move replaces [state] with a new snapshot rather than
/// editing the old one.
///
/// `initialBoard` overrides the random opening deal; it exists to restore a
/// saved game and to make tests deterministic. [restart] always deals a fresh
/// random board, never that one.
class GameController extends ChangeNotifier {
  GameController({
    required TileSpawner spawner,
    required BestScoreStore bestScoreStore,
    this.boardSize = defaultBoardSize,
    Board? initialBoard,
  })  : _spawner = spawner,
        _bestScoreStore = bestScoreStore {
    final Board board = initialBoard ?? _spawner.initialBoard(boardSize);
    _state = GameState(
      board: board,
      score: 0,
      bestScore: 0,
      // Derived, not assumed: a restored board may already be finished.
      status: board.hasMove ? GameStatus.playing : GameStatus.gameOver,
    );
  }

  static const int defaultBoardSize = 4;

  final TileSpawner _spawner;
  final BestScoreStore _bestScoreStore;
  final int boardSize;

  late GameState _state;

  GameState get state => _state;

  /// Movements from the most recent move, for the UI to animate.
  List<TileMovement> _lastMovements = <TileMovement>[];

  List<TileMovement> get lastMovements => List<TileMovement>.unmodifiable(
        _lastMovements,
      );

  /// Loads the stored best score. Call once at startup.
  ///
  /// A storage failure is not fatal: the game runs with a best score of 0
  /// rather than refusing to start.
  Future<void> loadBestScore() async {
    try {
      final int best = await _bestScoreStore.load();
      _state = _state.copyWith(bestScore: best);
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Could not load the best score: $error\n$stackTrace');
    }
  }

  /// Applies one swipe.
  ///
  /// Does nothing when the game is over, or when the swipe changes no tile —
  /// in that case no tile spawns and the score is untouched.
  void move(Direction direction) {
    if (_state.isGameOver) return;

    final MoveResult result = _state.board.move(direction);
    if (!result.hasChanged) {
      _lastMovements = <TileMovement>[];
      return;
    }

    final Board boardWithNewTile = _spawner.spawn(result.board);
    final int score = _state.score + result.gainedScore;

    _lastMovements = result.movements;
    _state = _state.copyWith(
      board: boardWithNewTile,
      score: score,
      bestScore: score > _state.bestScore ? score : _state.bestScore,
      status:
          boardWithNewTile.hasMove ? GameStatus.playing : GameStatus.gameOver,
    );
    notifyListeners();

    if (_state.isGameOver) {
      _persistBestScore();
    }
  }

  /// Starts a fresh game, keeping the best score.
  void restart() {
    _lastMovements = <TileMovement>[];
    _state = GameState(
      board: _spawner.initialBoard(boardSize),
      score: 0,
      bestScore: _state.bestScore,
      status: GameStatus.playing,
    );
    notifyListeners();
  }

  /// Writes the best score out. Failure is logged, never thrown at the player.
  Future<void> _persistBestScore() async {
    try {
      await _bestScoreStore.save(_state.bestScore);
    } catch (error, stackTrace) {
      debugPrint('Could not save the best score: $error\n$stackTrace');
    }
  }
}
