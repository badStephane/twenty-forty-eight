import 'difficulty.dart';

/// What the player asked for when they left the home screen.
///
/// The home screen decides *which* game to bring up; the controller still
/// owns how. Sealed rather than an enum because one of the three carries a
/// chosen size and level and another carries a date, and a bare enum would
/// have meant passing those alongside and hoping the pair matched.
sealed class GameStart {
  const GameStart();

  /// Pick up the saved game, or deal a fresh one when there is none.
  ///
  /// The launch the app has always performed, and still its default.
  const factory GameStart.resume() = ResumeSavedGame;

  /// Deal a new board of this size and level, replacing anything saved.
  const factory GameStart.fresh({
    required int boardSize,
    required Difficulty difficulty,
  }) = FreshGame;

  /// Play the challenge of the day containing [moment].
  const factory GameStart.daily(DateTime moment) = DailyRun;
}

/// See [GameStart.resume].
class ResumeSavedGame extends GameStart {
  const ResumeSavedGame();
}

/// See [GameStart.fresh].
class FreshGame extends GameStart {
  const FreshGame({required this.boardSize, required this.difficulty});

  final int boardSize;
  final Difficulty difficulty;
}

/// See [GameStart.daily].
class DailyRun extends GameStart {
  const DailyRun(this.moment);

  /// Read from the clock at the tap, not at app launch: a session left open
  /// overnight should start the challenge of the day the player is in.
  final DateTime moment;
}
