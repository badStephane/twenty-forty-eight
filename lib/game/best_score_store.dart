import 'difficulty.dart';

/// Persists the best score across sessions, one per board size and level.
///
/// Scores are split because they are not comparable. A 6x6 board gives far
/// more room to combine, and an easy game deals no 4s at all; a single
/// shared record would let one 6x6 or one easy game bury every other best
/// for good, which makes the number meaningless.
abstract class BestScoreStore {
  Future<int> load(int boardSize, Difficulty difficulty);

  Future<void> save(int boardSize, Difficulty difficulty, int score);
}

/// A store that keeps its values for the lifetime of the process only.
class InMemoryBestScoreStore implements BestScoreStore {
  InMemoryBestScoreStore([
    int initial = 0,
    int boardSize = 4,
    Difficulty difficulty = Difficulty.classic,
  ]) : _best = <String, int>{_keyFor(boardSize, difficulty): initial};

  final Map<String, int> _best;

  static String _keyFor(int boardSize, Difficulty difficulty) =>
      '$boardSize-${difficulty.name}';

  @override
  Future<int> load(int boardSize, Difficulty difficulty) async =>
      _best[_keyFor(boardSize, difficulty)] ?? 0;

  @override
  Future<void> save(int boardSize, Difficulty difficulty, int score) async =>
      _best[_keyFor(boardSize, difficulty)] = score;
}
