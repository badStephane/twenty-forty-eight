/// The game's physical feedback.
///
/// An interface, like [SoundPlayer], so the engine never depends on Flutter's
/// services layer and tests can assert on what *would* have been felt.
///
/// Named for the moments worth feeling rather than for impact strengths: the
/// engine decides what matters, the platform layer decides how hard it taps.
///
/// There is no mute setting. Haptics are what a player relies on *instead* of
/// sound in a quiet place, so tying the two together would be backwards, and
/// both iOS and Android already offer a system-wide switch.
abstract class Haptics {
  /// Two tiles combined.
  void merge();

  /// A swipe that moved nothing. Worth reporting precisely because nothing
  /// else does: without it a blocked swipe is indistinguishable from a
  /// frozen app.
  void blocked();

  /// A tile bigger than any before it was built.
  ///
  /// Distinct from [merge] because it is rare and earned: a merge that
  /// happens to also be a record should not feel like every other merge.
  void milestone();

  /// The target tile was built.
  void win();

  /// No legal move is left.
  void gameOver();
}

/// Haptics that do nothing. Used in tests and wherever there is no motor.
class SilentHaptics implements Haptics {
  const SilentHaptics();

  @override
  void merge() {}

  @override
  void blocked() {}

  @override
  void milestone() {}

  @override
  void win() {}

  @override
  void gameOver() {}
}
