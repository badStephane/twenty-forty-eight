import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/saved_game.dart';
import '../game/saved_game_store.dart';

/// The game in progress, stored as JSON in `shared_preferences`.
///
/// The JSON lives here rather than in `lib/game/`: the engine knows how to
/// describe a game as a plain map, and this layer alone knows it ends up as
/// a string on disk.
///
/// A read that cannot be parsed is treated as no saved game and the entry is
/// dropped. Keeping unreadable bytes around would mean failing the same way
/// on every launch.
class SharedPreferencesSavedGameStore implements SavedGameStore {
  static const String _key = 'saved_game';

  @override
  Future<SavedGame?> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_key);
    if (raw == null) return null;

    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (error) {
      debugPrint('Saved game is not valid JSON, discarding it: $error');
      await prefs.remove(_key);
      return null;
    }

    if (decoded is! Map<String, Object?>) {
      await prefs.remove(_key);
      return null;
    }

    final SavedGame? game = SavedGame.fromMap(decoded);
    if (game == null) await prefs.remove(_key);
    return game;
  }

  @override
  Future<void> save(SavedGame game) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(game.toMap()));
  }

  @override
  Future<void> clear() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
