/// The ladder of tiles a player climbs, and when a rung is worth announcing.
///
/// Pure arithmetic, deliberately knowing nothing about the game's winning
/// value: whether 2048 deserves its own treatment is a question for whoever
/// owns the win, not for the ladder.
abstract final class Milestone {
  /// Below this, a doubling happens every few seconds. Announcing those
  /// would be noise rather than news, and would cheapen the ones that are.
  static const int celebrationFloor = 128;

  /// The tile to aim for, given the best one on the board.
  ///
  /// Carries on past the winning tile, because play does.
  static int nextAfter(int highestValue) =>
      highestValue < 2 ? 2 : highestValue * 2;

  /// The milestone a move just earned, or null when it earned none.
  static int? reached({required int before, required int after}) {
    if (after <= before) return null;
    if (after < celebrationFloor) return null;
    return after;
  }
}
