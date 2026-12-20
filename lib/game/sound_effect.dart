/// The sounds the game can make.
///
/// Named for what happened in the game, not for the file that plays: the
/// engine decides *when* a merge is worth hearing, and the audio layer alone
/// decides what a merge sounds like.
enum SoundEffect {
  /// Tiles slid, but nothing combined.
  move,

  /// Two tiles combined.
  merge,

  /// A tile bigger than any before it was built.
  milestone,

  /// No legal move is left.
  gameOver,
}
