import 'saved_game.dart';

/// Keeps the game in progress, so closing the app does not lose the board.
abstract class SavedGameStore {
  /// The stored game, or null when there is none or it cannot be read.
  Future<SavedGame?> load();

  Future<void> save(SavedGame game);

  Future<void> clear();
}

/// A store that keeps its value for the lifetime of the process only.
class InMemorySavedGameStore implements SavedGameStore {
  SavedGame? _game;

  @override
  Future<SavedGame?> load() async => _game;

  @override
  Future<void> save(SavedGame game) async => _game = game;

  @override
  Future<void> clear() async => _game = null;
}
