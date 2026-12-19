import 'package:shared_preferences/shared_preferences.dart';

import '../game/best_score_store.dart';

/// Best scores backed by `shared_preferences`, one entry per board size.
///
/// Reads fall back to 0 rather than throwing: a missing or corrupt preference
/// must not stop someone playing. Writes surface their error to the caller,
/// which decides whether a failed save is worth telling the player about.
class SharedPreferencesBestScoreStore implements BestScoreStore {
  static String _keyFor(int boardSize) => 'best_score_$boardSize';

  @override
  Future<int> load(int boardSize) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int? stored = prefs.getInt(_keyFor(boardSize));
    if (stored == null || stored < 0) return 0;
    return stored;
  }

  @override
  Future<void> save(int boardSize, int score) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyFor(boardSize), score);
  }
}
