/// Persists the best score across sessions.
///
/// An interface so the game logic never depends on a storage plugin: tests use
/// [InMemoryBestScoreStore], the app uses the `shared_preferences` one under
/// `lib/data/`.
abstract class BestScoreStore {
  Future<int> load();

  Future<void> save(int score);
}

/// A store that keeps the value for the lifetime of the process only.
class InMemoryBestScoreStore implements BestScoreStore {
  InMemoryBestScoreStore([this._best = 0]);

  int _best;

  @override
  Future<int> load() async => _best;

  @override
  Future<void> save(int score) async => _best = score;
}
