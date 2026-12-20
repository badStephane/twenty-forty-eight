import 'package:flutter/foundation.dart';

import 'best_score_store.dart';
import 'board.dart';
import 'difficulty.dart';
import 'difficulty_store.dart';
import 'direction.dart';
import 'game_state.dart';
import 'move_result.dart';
import 'sound_effect.dart';
import 'sound_player.dart';
import 'sound_preference_store.dart';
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
    SoundPlayer soundPlayer = const SilentSoundPlayer(),
    SoundPreferenceStore? soundPreferenceStore,
    DifficultyStore? difficultyStore,
    int boardSize = defaultBoardSize,
    Board? initialBoard,
  })  : _spawner = spawner,
        _difficultyStore = difficultyStore ?? InMemoryDifficultyStore(),
        _bestScoreStore = bestScoreStore,
        _soundPlayer = soundPlayer,
        _soundPreferenceStore =
            soundPreferenceStore ?? InMemorySoundPreferenceStore(),
        _boardSize = boardSize {
    final Board board = initialBoard ?? _spawner.initialBoard(boardSize);
    // A supplied board was numbered by someone else's generator; keep the
    // spawner clear of the ids it already uses.
    _spawner.ids.reserveAbove(board.highestTileId);
    _state = GameState(
      board: board,
      score: 0,
      bestScore: 0,
      // Derived, not assumed: a restored board may already be finished.
      status: board.hasMove ? GameStatus.playing : GameStatus.gameOver,
    );
  }

  static const int defaultBoardSize = 4;

  /// Board sizes a player may pick between.
  static const List<int> availableBoardSizes = <int>[4, 5, 6];

  TileSpawner _spawner;
  final BestScoreStore _bestScoreStore;
  final DifficultyStore _difficultyStore;

  /// The level in play. Read from the spawner, which is what it actually
  /// changes, so the two can never drift apart.
  Difficulty get difficulty => _spawner.difficulty;
  final SoundPlayer _soundPlayer;
  final SoundPreferenceStore _soundPreferenceStore;

  /// Sound starts on, and is turned off only by a stored choice or the
  /// player's own tap: a silent game would look broken.
  bool _isSoundOn = true;

  bool get isSoundOn => _isSoundOn;

  int _boardSize;

  int get boardSize => _boardSize;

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
      final int best = await _bestScoreStore.load(_boardSize, difficulty);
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
    // Game over speaks for itself; a merge chime under it would only clutter
    // the moment. Otherwise a merge outranks the plain slide tick.
    if (_state.isGameOver) {
      _play(SoundEffect.gameOver);
    } else {
      _play(result.gainedScore > 0 ? SoundEffect.merge : SoundEffect.move);
    }

    notifyListeners();

    if (_state.isGameOver) {
      _persistBestScore();
    }
  }

  /// Turns sound on or off, and remembers the choice.
  Future<void> toggleSound() async {
    _isSoundOn = !_isSoundOn;
    notifyListeners();
    try {
      await _soundPreferenceStore.save(isSoundOn: _isSoundOn);
    } catch (error, stackTrace) {
      debugPrint('Could not save the sound setting: $error\n$stackTrace');
    }
  }

  /// Loads the stored sound choice. Call once at startup.
  Future<void> loadSoundPreference() async {
    try {
      _isSoundOn = await _soundPreferenceStore.load();
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Could not load the sound setting: $error\n$stackTrace');
    }
  }

  /// Plays an effect, unless muted.
  ///
  /// A broken audio stack is a nuisance, never a reason to lose a move, so
  /// the failure is logged and swallowed here rather than reaching the game.
  void _play(SoundEffect effect) {
    if (!_isSoundOn) return;
    try {
      _soundPlayer.play(effect);
    } catch (error, stackTrace) {
      debugPrint('Could not play $effect: $error\n$stackTrace');
    }
  }

  /// Starts a fresh game on the current board size, keeping the best score.
  void restart() {
    _dealFreshBoard(bestScore: _state.bestScore);
    notifyListeners();
  }

  /// Switches to a different board size and deals a fresh game.
  ///
  /// The best score is reloaded for the new size, since records are kept per
  /// size. Does nothing when the size is already the current one, so tapping
  /// the size you are on does not wipe your game.
  Future<void> changeBoardSize(int size) async {
    if (!availableBoardSizes.contains(size)) {
      throw ArgumentError.value(size, 'size', 'Unsupported board size');
    }
    if (size == _boardSize) return;
    _boardSize = size;
    _dealFreshBoard(bestScore: 0);
    notifyListeners();
    await loadBestScore();
  }

  /// Switches level and deals a fresh game, keeping the board size.
  ///
  /// Mid-game the odds have already shaped the board, so changing them in
  /// place would be neither fair nor meaningful. The best score is reloaded
  /// because records are kept per level. Does nothing when the level is
  /// already the current one, so tapping where you are does not wipe a game.
  Future<void> changeDifficulty(Difficulty difficulty) async {
    if (difficulty == _spawner.difficulty) return;
    _spawner = _spawner.withDifficulty(difficulty);
    _dealFreshBoard(bestScore: 0);
    notifyListeners();
    try {
      await _difficultyStore.save(difficulty);
    } catch (error, stackTrace) {
      debugPrint('Could not save the difficulty: $error\n$stackTrace');
    }
    await loadBestScore();
  }

  /// Loads the stored level. Call once at startup, before [loadBestScore].
  Future<void> loadDifficulty() async {
    try {
      final Difficulty stored = await _difficultyStore.load();
      if (stored == _spawner.difficulty) return;
      _spawner = _spawner.withDifficulty(stored);
      _dealFreshBoard(bestScore: 0);
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Could not load the difficulty: $error\n$stackTrace');
    }
  }

  void _dealFreshBoard({required int bestScore}) {
    _lastMovements = <TileMovement>[];
    final Board board = _spawner.initialBoard(_boardSize);
    _state = GameState(
      board: board,
      score: 0,
      bestScore: bestScore,
      status: board.hasMove ? GameStatus.playing : GameStatus.gameOver,
    );
  }

  @override
  void dispose() {
    _soundPlayer.dispose();
    super.dispose();
  }

  /// Writes the best score out. Failure is logged, never thrown at the player.
  Future<void> _persistBestScore() async {
    try {
      await _bestScoreStore.save(_boardSize, difficulty, _state.bestScore);
    } catch (error, stackTrace) {
      debugPrint('Could not save the best score: $error\n$stackTrace');
    }
  }
}
