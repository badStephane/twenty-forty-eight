import 'package:shared_preferences/shared_preferences.dart';

import '../game/daily_best_store.dart';

/// Stores each day's best score under its own key.
///
/// One key per day played is a handful of bytes, and keeping the old ones
/// means the history is already there should the game ever want to show it.
class SharedPreferencesDailyBestStore implements DailyBestStore {
  static const String keyPrefix = 'daily_best_';

  static String _keyFor(String dayKey) => '$keyPrefix$dayKey';

  @override
  Future<int> load(String dayKey) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyFor(dayKey)) ?? 0;
  }

  @override
  Future<void> save(String dayKey, int score) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyFor(dayKey), score);
  }
}
