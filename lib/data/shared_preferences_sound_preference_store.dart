import 'package:shared_preferences/shared_preferences.dart';

import '../game/sound_preference_store.dart';

/// The sound setting, backed by `shared_preferences`.
///
/// A missing entry reads as "on", which is the sensible default for a first
/// launch and also what a corrupt preference should fall back to: a game
/// that is unexpectedly silent reads as broken.
class SharedPreferencesSoundPreferenceStore implements SoundPreferenceStore {
  static const String _key = 'sound_on';

  @override
  Future<bool> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? true;
  }

  @override
  Future<void> save({required bool isSoundOn}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, isSoundOn);
  }
}
