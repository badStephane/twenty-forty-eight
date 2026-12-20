import 'dart:math';

import 'package:flutter/foundation.dart';

import 'best_score_store.dart';
import 'board.dart';
import 'daily_best_store.dart';
import 'daily_challenge.dart';
import 'difficulty.dart';
import 'difficulty_store.dart';
import 'direction.dart';
import 'game_start.dart';
import 'game_state.dart';
import 'haptics.dart';
import 'milestone.dart';
import 'move_result.dart';
import 'saved_game.dart';
import 'saved_game_store.dart';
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
    Haptics haptics = const SilentHaptics(),
    SoundPreferenceStore? soundPreferenceStore,
    DifficultyStore? difficultyStore,
    SavedGameStore? savedGameStore,
    DailyBestStore? dailyBestStore,
    int boardSize = defaultBoardSize,
    Board? initialBoard,
  })  : _spawner = spawner,
        _difficultyStore = difficultyStore ?? InMemoryDifficultyStore(),
        _savedGameStore = savedGameStore ?? InMemorySavedGameStore(),
        _dailyBestStore = dailyBestStore ?? InMemoryDailyBestStore(),
        _bestScoreStore = bestScoreStore,
        _soundPlayer = soundPlayer,
        _haptics = haptics,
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

  /// The tile the game is named after, and its stated objective.
  ///
  /// Deliberately the same on every board size. 2048 is easier to reach on a
  /// 6x6, but scaling the target would mean the game no longer asks what its
  /// own title says it asks.
  static const int winningValue = 2048;

  static const int defaultBoardSize = 4;

  /// Board sizes a player may pick between.
  static const List<int> availableBoardSizes = <int>[4, 5, 6];

  TileSpawner _spawner;
  final BestScoreStore _bestScoreStore;
  final DifficultyStore _difficultyStore;
  final SavedGameStore _savedGameStore;
  final DailyBestStore _dailyBestStore;

  /// The challenge being played, or null during ordinary free play.
  DailyChallenge? _daily;

  /// The free-play spawner, set aside while the daily runs so that leaving
  /// the challenge puts the original source of randomness back rather than
  /// inventing a new one.
  TileSpawner? _freePlaySpawner;

  DailyChallenge? get dailyChallenge => _daily;

  bool get isPlayingDaily => _daily != null;

  /// The level in play. Read from the spawner, which is what it actually
  /// changes, so the two can never drift apart.
  Difficulty get difficulty => _spawner.difficulty;
  final SoundPlayer _soundPlayer;
  final Haptics _haptics;
  final SoundPreferenceStore _soundPreferenceStore;

  /// Sound starts on, and is turned off only by a stored choice or the
  /// player's own tap: a silent game would look broken.
  bool _isSoundOn = true;

  bool get isSoundOn => _isSoundOn;

  int _boardSize;

  int get boardSize => _boardSize;

  late GameState _state;

  GameState get state => _state;

  /// The state from just before the last move, or null when there is
  /// nothing to go back to.
  ///
  /// One step only. Keeping a full history would let a player walk back out
  /// of every mistake, which is no longer the same game. It also lives in
  /// memory only: undo is for the move you just regretted, not for last week.
  GameState? _undoState;

  bool get canUndo => _undoState != null;

  /// The best tile in play.
  int get highestTile => _state.board.highestValue;

  /// The tile to aim for next. Always one rung up from [highestTile], so
  /// the game offers a goal that is in reach even when 2048 is not.
  int get nextGoal => Milestone.nextAfter(highestTile);

  /// The record the last move broke, or null when it broke none.
  ///
  /// A one-move event rather than lasting state, like [lastMovements]: the
  /// view plays it and the next move clears it.
  int? _milestoneJustReached;

  int? get milestoneJustReached => _milestoneJustReached;

  /// Movements from the most recent move, for the UI to animate.
  List<TileMovement> _lastMovements = <TileMovement>[];

  List<TileMovement> get lastMovements => List<TileMovement>.unmodifiable(
        _lastMovements,
      );

  /// Brings the controller up: settings, then the game the player asked for.
  ///
  /// The single startup path, whichever button on the home screen led here.
  /// Order matters in all three. The sound setting comes first because it
  /// belongs to the app rather than to any one game, and the best score is
  /// loaded last because which record applies depends on the size and the
  /// level the game ends up with.
  ///
  /// Defaults to [GameStart.resume], which is what launching straight into
  /// the board has always meant.
  Future<void> start([GameStart intent = const GameStart.resume()]) async {
    await loadSoundPreference();
    switch (intent) {
      case ResumeSavedGame():
        // A saved game carries its own board size and level, so it is
        // restored before anything that would deal a fresh board.
        final bool resumed = await _resumeSavedGame();
        if (!resumed) await loadDifficulty();
      case FreshGame(:final int boardSize, :final Difficulty difficulty):
        _requireSupportedSize(boardSize);
        _boardSize = boardSize;
        _spawner = _spawner.copyWith(difficulty: difficulty);
        _dealFreshBoard(bestScore: 0);
        notifyListeners();
        // Written out at once, and the level remembered: the home screen
        // must offer to continue *this* game, not the one it replaced.
        await _persistGame();
        await _saveDifficulty(difficulty);
      case DailyRun(:final DateTime moment):
        // Loads its own record, from the daily store rather than this one.
        await startDailyChallenge(moment);
        return;
    }
    await loadBestScore();
  }

  void _requireSupportedSize(int size) {
    if (!availableBoardSizes.contains(size)) {
      throw ArgumentError.value(size, 'size', 'Unsupported board size');
    }
  }

  /// Remembers the level. A storage failure costs the next launch's default,
  /// never the game being played.
  Future<void> _saveDifficulty(Difficulty difficulty) async {
    try {
      await _difficultyStore.save(difficulty);
    } catch (error, stackTrace) {
      debugPrint('Could not save the difficulty: $error\n$stackTrace');
    }
  }

  /// Puts a stored game back on the board. False when there is none.
  Future<bool> _resumeSavedGame() async {
    SavedGame? saved;
    try {
      saved = await _savedGameStore.load();
    } catch (error, stackTrace) {
      debugPrint('Could not read the saved game: $error\n$stackTrace');
      return false;
    }
    if (saved == null) return false;

    _boardSize = saved.board.size;
    _spawner = _spawner.copyWith(difficulty: saved.difficulty);
    // The saved tiles keep their ids; the spawner must not reissue them.
    _spawner.ids.reserveAbove(saved.board.highestTileId);
    _lastMovements = <TileMovement>[];
    // Whatever record the board holds was earned in an earlier sitting.
    _milestoneJustReached = null;
    _state = GameState(
      board: saved.board,
      score: saved.score,
      bestScore: 0,
      // The win was announced when it happened. Resuming mid-game should
      // not replay the moment, only remember that it occurred.
      hasWon: saved.hasWon,
      status: saved.board.hasMove ? GameStatus.playing : GameStatus.gameOver,
    );
    notifyListeners();
    return true;
  }

  /// Writes the game in progress out, so closing the app does not lose it.
  ///
  /// Fire-and-forget, like the other stores: a failed write costs a resume,
  /// never a move.
  Future<void> _persistGame() async {
    // A daily run is never written out. The internal state of a `Random`
    // cannot be serialised, so a resumed challenge would spawn differently
    // from one played in a single sitting — the scores would stop being
    // comparable, which is the only reason the mode exists. Not resuming is
    // the honest failure; resuming wrong is the silent one. The free game
    // saved underneath is therefore left exactly as it was.
    if (isPlayingDaily) return;
    try {
      await _savedGameStore.save(SavedGame(
        board: _state.board,
        score: _state.score,
        difficulty: difficulty,
        hasWon: _state.hasWon,
      ));
    } catch (error, stackTrace) {
      debugPrint('Could not save the game: $error\n$stackTrace');
    }
  }

  /// Loads the stored best score. Call once at startup.
  ///
  /// A storage failure is not fatal: the game runs with a best score of 0
  /// rather than refusing to start.
  Future<void> loadBestScore() async {
    try {
      final DailyChallenge? challenge = _daily;
      final int best = challenge == null
          ? await _bestScoreStore.load(_boardSize, difficulty)
          : await _dailyBestStore.load(challenge.key);
      _state = _state.copyWith(bestScore: best);
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Could not load the best score: $error\n$stackTrace');
    }
  }

  /// What a swipe would do, without doing it.
  ///
  /// Lets the view draw a move under the player's finger before they have
  /// committed to it. The board is a value, so asking the question costs
  /// nothing and changes nothing.
  ///
  /// Empty when the move would change no tile, and empty while the game is
  /// finished or the win is on screen — the same conditions under which
  /// [move] refuses, so a drag can never preview a move that releasing it
  /// would not play.
  List<TileMovement> previewMove(Direction direction) {
    if (_state.isGameOver || _state.isWon) return const <TileMovement>[];
    final MoveResult result = _state.board.move(direction);
    return result.hasChanged ? result.movements : const <TileMovement>[];
  }

  /// Applies one swipe.
  ///
  /// Does nothing when the game is over, or when the swipe changes no tile —
  /// in that case no tile spawns and the score is untouched.
  void move(Direction direction) {
    // Also blocked while the win is on screen: the overlay covers the board,
    // so a swipe behind it would move tiles the player cannot see.
    if (_state.isGameOver || _state.isWon) return;

    // Cleared up front, so a blocked swipe cannot leave the last move's
    // celebration standing.
    _milestoneJustReached = null;
    final int highestBefore = highestTile;

    final MoveResult result = _state.board.move(direction);
    if (!result.hasChanged) {
      _lastMovements = <TileMovement>[];
      // Nothing moved and nothing sounds. Without this the swipe is
      // indistinguishable from the game having stopped responding.
      _feel(_haptics.blocked);
      return;
    }

    // Snapshot before anything changes, so undo returns to exactly here.
    _undoState = _state;

    final Board boardWithNewTile = _spawner.spawn(result.board);
    final int score = _state.score + result.gainedScore;

    // The win is announced the first time the target appears, even if that
    // same move left no legal follow-up: reaching 2048 is the point of the
    // game and is worth saying out loud. continuePlaying() then finds the
    // dead board and ends things properly.
    final bool hasJustWon =
        !_state.hasWon && boardWithNewTile.highestValue >= winningValue;

    _lastMovements = result.movements;
    _state = _state.copyWith(
      board: boardWithNewTile,
      score: score,
      bestScore: score > _state.bestScore ? score : _state.bestScore,
      hasWon: _state.hasWon || hasJustWon,
      status: switch ((hasJustWon, boardWithNewTile.hasMove)) {
        (true, _) => GameStatus.won,
        (false, true) => GameStatus.playing,
        (false, false) => GameStatus.gameOver,
      },
    );
    // Measured before the spawn: a record is earned by merging, never
    // handed over by a lucky deal. Neither ending shares the moment — the
    // win has its overlay, and announcing a best-ever tile over a game-over
    // card would be two contradictory things said at once.
    final int? milestone = hasJustWon || _state.isGameOver
        ? null
        : Milestone.reached(
            before: highestBefore,
            after: result.board.highestValue,
          );
    _milestoneJustReached = milestone;

    // Game over speaks for itself; a merge chime under it would only clutter
    // the moment. Otherwise a merge outranks the plain slide tick.
    if (_state.isGameOver) {
      _play(SoundEffect.gameOver);
      _feel(_haptics.gameOver);
    } else if (hasJustWon) {
      _play(SoundEffect.merge);
      _feel(_haptics.win);
    } else if (milestone != null) {
      _play(SoundEffect.milestone);
      _feel(_haptics.milestone);
    } else if (result.gainedScore > 0) {
      _play(SoundEffect.merge);
      _feel(_haptics.merge);
    } else {
      // No buzz on a plain slide: felt on every swipe it would be noise.
      _play(SoundEffect.move);
    }

    notifyListeners();
    _persistGame();

    // A win is a natural checkpoint, even though play may continue. A daily
    // run is recorded on every move instead: it is never saved, so closing
    // the app mid-attempt would otherwise lose the score outright.
    if (_state.isGameOver || hasJustWon || isPlayingDaily) {
      _persistBestScore();
    }
  }

  /// Steps back to just before the last move.
  ///
  /// Available once per move, and after a game has ended — rescuing a game
  /// you did not mean to lose is most of the point.
  ///
  /// The best score is left standing: it was genuinely reached, and walking
  /// it back would make the record a function of how often you undo.
  void undo() {
    final GameState? previous = _undoState;
    if (previous == null) return;
    _undoState = null;
    _lastMovements = <TileMovement>[];
    // The record is being taken back along with the move that set it.
    _milestoneJustReached = null;
    _state = previous.copyWith(bestScore: _state.bestScore);
    notifyListeners();
    _persistGame();
  }

  /// Dismisses the win and carries on with the same board.
  ///
  /// Ends the game instead when the winning move happened to be the last
  /// legal one, since there is nothing to carry on with.
  void continuePlaying() {
    if (!_state.isWon) return;
    _state = _state.copyWith(
      status: _state.board.hasMove ? GameStatus.playing : GameStatus.gameOver,
    );
    notifyListeners();
    _persistGame();
    if (_state.isGameOver) _persistBestScore();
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

  /// Fires one haptic.
  ///
  /// Swallows failures for the same reason [_play] does: a device whose
  /// motor refuses must still be playable.
  void _feel(void Function() buzz) {
    try {
      buzz();
    } catch (error, stackTrace) {
      debugPrint('Could not play a haptic: $error\n$stackTrace');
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
  ///
  /// During the daily challenge this replays the very same board: the whole
  /// day is one puzzle, so a retry has to be a retry of that puzzle. The id
  /// generator is untouched, so the replayed tiles are new tiles as far as
  /// the animations are concerned.
  void restart() {
    final DailyChallenge? challenge = _daily;
    if (challenge != null) {
      _spawner = _spawner.copyWith(random: Random(challenge.seed));
    }
    _dealFreshBoard(bestScore: _state.bestScore);
    notifyListeners();
    _persistGame();
  }

  /// Switches to a different board size and deals a fresh game.
  ///
  /// The best score is reloaded for the new size, since records are kept per
  /// size. Does nothing when the size is already the current one, so tapping
  /// the size you are on does not wipe your game.
  Future<void> changeBoardSize(int size) async {
    _requireSupportedSize(size);
    if (isPlayingDaily) return;
    if (size == _boardSize) return;
    _boardSize = size;
    _dealFreshBoard(bestScore: 0);
    notifyListeners();
    await _persistGame();
    await loadBestScore();
  }

  /// Switches level and deals a fresh game, keeping the board size.
  ///
  /// Mid-game the odds have already shaped the board, so changing them in
  /// place would be neither fair nor meaningful. The best score is reloaded
  /// because records are kept per level. Does nothing when the level is
  /// already the current one, so tapping where you are does not wipe a game.
  Future<void> changeDifficulty(Difficulty difficulty) async {
    if (isPlayingDaily) return;
    if (difficulty == _spawner.difficulty) return;
    _spawner = _spawner.copyWith(difficulty: difficulty);
    _dealFreshBoard(bestScore: 0);
    notifyListeners();
    await _persistGame();
    await _saveDifficulty(difficulty);
    await loadBestScore();
  }

  /// Loads the stored level. Call once at startup, before [loadBestScore].
  Future<void> loadDifficulty() async {
    try {
      final Difficulty stored = await _difficultyStore.load();
      if (stored == _spawner.difficulty) return;
      _spawner = _spawner.copyWith(difficulty: stored);
      _dealFreshBoard(bestScore: 0);
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Could not load the difficulty: $error\n$stackTrace');
    }
  }

  /// Starts the challenge of the day containing [moment].
  ///
  /// Takes the moment rather than reading the clock so that tests, and any
  /// future "yesterday's challenge" screen, can name the day they mean.
  Future<void> startDailyChallenge(DateTime moment) async {
    final DailyChallenge challenge = DailyChallenge.on(moment);
    _freePlaySpawner ??= _spawner;
    _daily = challenge;
    _boardSize = DailyChallenge.boardSize;
    _spawner = _spawner.copyWith(
      random: Random(challenge.seed),
      difficulty: DailyChallenge.difficulty,
    );
    _dealFreshBoard(bestScore: 0);
    notifyListeners();
    await loadBestScore();
  }

  /// Leaves the challenge and hands the free game back.
  ///
  /// The saved game was never overwritten, so this is a plain resume. When
  /// there was nothing saved, a fresh game is dealt instead.
  Future<void> leaveDailyChallenge() async {
    if (_daily == null) return;
    _daily = null;
    _spawner = _freePlaySpawner ?? _spawner;
    _freePlaySpawner = null;
    final bool resumed = await _resumeSavedGame();
    if (!resumed) _dealFreshBoard(bestScore: 0);
    notifyListeners();
    await loadBestScore();
  }

  void _dealFreshBoard({required int bestScore}) {
    _lastMovements = <TileMovement>[];
    _milestoneJustReached = null;
    // A new board has no past worth returning to.
    _undoState = null;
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
      final DailyChallenge? challenge = _daily;
      if (challenge == null) {
        await _bestScoreStore.save(_boardSize, difficulty, _state.bestScore);
      } else {
        await _dailyBestStore.save(challenge.key, _state.bestScore);
      }
    } catch (error, stackTrace) {
      debugPrint('Could not save the best score: $error\n$stackTrace');
    }
  }
}
