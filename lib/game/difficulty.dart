/// How hostile the spawner is.
///
/// The README fixes almost everything a difficulty setting might otherwise
/// touch: tiles are worth 2 or 4, a game opens with 3 or 4 of them, and a new
/// tile lands in a *random* empty cell. That leaves one honest lever — how
/// often a spawned tile is a 4 — and it happens to be the one players feel
/// most. A board fed 4s fills faster and offers fewer easy pairs.
enum Difficulty {
  /// Only 2s. Every tile can pair with any other, so the board stays open.
  easy('Easy', 0.0),

  /// The original game's odds.
  classic('Classic', 0.1),

  /// 4s often enough to clutter the board and break up chains.
  hard('Hard', 0.35);

  const Difficulty(this.label, this.fourProbability);

  /// Shown to the player.
  final String label;

  /// Chance that a spawned tile is a 4 rather than a 2.
  final double fourProbability;
}
