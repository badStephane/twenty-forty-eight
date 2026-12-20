import 'difficulty.dart';

/// Remembers the chosen difficulty across sessions.
abstract class DifficultyStore {
  Future<Difficulty> load();

  Future<void> save(Difficulty difficulty);
}

/// A store that keeps its value for the lifetime of the process only.
class InMemoryDifficultyStore implements DifficultyStore {
  InMemoryDifficultyStore([this._difficulty = Difficulty.classic]);

  Difficulty _difficulty;

  @override
  Future<Difficulty> load() async => _difficulty;

  @override
  Future<void> save(Difficulty difficulty) async => _difficulty = difficulty;
}
