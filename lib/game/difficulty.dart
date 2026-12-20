/// How hostile the spawner is.
///
/// A level is defined by the values it deals and how often — [spawnWeights].
///
/// The core brief fixes nearly everything else a difficulty setting might
/// touch: a game opens with 3 or 4 tiles, and a new tile lands in a *random*
/// empty cell. So a level changes what comes out of the bag, nothing more.
///
/// [easy], [classic] and [hard] all stay within the brief's "2 or 4". Only
/// [chaos] departs from it, and only because the bonus section invites it:
/// "the ability to choose tile values (e.g. 2, 4, 8, ...)".
enum Difficulty {
  /// Only 2s. Every tile can pair with any other, so the board stays open.
  easy('Easy', <int, double>{2: 1.0}),

  /// The original game's odds.
  classic('Classic', <int, double>{2: 0.9, 4: 0.1}),

  /// 4s often enough to clutter the board and break up chains.
  hard('Hard', <int, double>{2: 0.65, 4: 0.35}),

  /// Deals 8s too. A different game rather than simply a harder one: an 8
  /// pairs with neither a 2 nor a 4, so it sits in the way until the board
  /// catches up with it — but it also skips two merges' worth of work once
  /// it does. Kept to one spawn in ten, which clutters without choking.
  chaos('Chaos', <int, double>{2: 0.6, 4: 0.3, 8: 0.1});

  const Difficulty(this.label, this.spawnWeights);

  /// Shown to the player.
  final String label;

  /// Value to the chance of a spawned tile taking it. Sums to 1.
  ///
  /// Insertion order is the draw order, so it must stay ascending.
  final Map<int, double> spawnWeights;

  /// Chance that a spawned tile is a 4.
  ///
  /// Kept as a named idea because it is the number that separates the three
  /// levels inside the brief's rules; [chaos] is not described by it alone.
  double get fourProbability => spawnWeights[4] ?? 0;
}
