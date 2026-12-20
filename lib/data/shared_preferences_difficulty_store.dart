import 'package:shared_preferences/shared_preferences.dart';

import '../game/difficulty.dart';
import '../game/difficulty_store.dart';

/// The chosen difficulty, backed by `shared_preferences`.
///
/// Stored by name rather than by index, so reordering the enum cannot
/// silently change what a returning player is set to. An unknown or missing
/// name falls back to [Difficulty.classic], the original game's rules.
class SharedPreferencesDifficultyStore implements DifficultyStore {
  static const String _key = 'difficulty';

  @override
  Future<Difficulty> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? stored = prefs.getString(_key);
    return Difficulty.values.firstWhere(
      (Difficulty difficulty) => difficulty.name == stored,
      orElse: () => Difficulty.classic,
    );
  }

  @override
  Future<void> save(Difficulty difficulty) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, difficulty.name);
  }
}
