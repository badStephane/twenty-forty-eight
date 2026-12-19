/// Persists the best score across sessions, one per board size.
///
/// Scores are kept per size because they are not comparable: a 6x6 board
/// gives far more room to combine, so a single shared record would let one
/// 6x6 game bury the 4x4 best for good.
abstract class BestScoreStore {
  Future<int> load(int boardSize);

  Future<void> save(int boardSize, int score);
}

/// A store that keeps its values for the lifetime of the process only.
class InMemoryBestScoreStore implements BestScoreStore {
  InMemoryBestScoreStore([int initial = 0, int boardSize = 4])
      : _best = <int, int>{boardSize: initial};

  final Map<int, int> _best;

  @override
  Future<int> load(int boardSize) async => _best[boardSize] ?? 0;

  @override
  Future<void> save(int boardSize, int score) async => _best[boardSize] = score;
}
