import 'difficulty.dart';

/// The challenge of one calendar day: the same opening board for everyone
/// who plays it.
///
/// The whole point is comparability, so nothing here depends on the device.
/// The board is derived from the date alone, and the board size and level
/// are pinned — a 6x6 Easy run and a 4x4 Hard run do not produce scores
/// worth putting side by side.
///
/// The date is read in the player's own time zone rather than UTC, so the
/// challenge changes when their calendar says a new day has started.
class DailyChallenge {
  const DailyChallenge._(this.year, this.month, this.day);

  /// The challenge covering [moment]. The time of day is discarded.
  factory DailyChallenge.on(DateTime moment) =>
      DailyChallenge._(moment.year, moment.month, moment.day);

  /// Pinned, so two scores for the same day mean the same thing.
  static const int boardSize = 4;
  static const Difficulty difficulty = Difficulty.classic;

  final int year;
  final int month;
  final int day;

  /// What seeds the day's `Random`.
  ///
  /// Packed as yyyymmdd rather than a hash: two days are never the same
  /// number, and the seed can be read back by eye when a board needs
  /// explaining.
  int get seed => year * 10000 + month * 100 + day;

  /// How the day is keyed in storage, and sorts correctly as plain text.
  String get key => '$year-${_padded(month)}-${_padded(day)}';

  static String _padded(int value) => value.toString().padLeft(2, '0');

  @override
  bool operator ==(Object other) =>
      other is DailyChallenge &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => seed;

  @override
  String toString() => 'DailyChallenge($key)';
}
