import 'package:flutter/material.dart';

import 'data/audio_players_sound_player.dart';
import 'data/shared_preferences_best_score_store.dart';
import 'data/shared_preferences_daily_best_store.dart';
import 'data/shared_preferences_difficulty_store.dart';
import 'data/shared_preferences_saved_game_store.dart';
import 'data/system_haptics.dart';
import 'data/shared_preferences_sound_preference_store.dart';
import 'game/best_score_store.dart';
import 'game/board.dart';
import 'game/daily_best_store.dart';
import 'game/difficulty_store.dart';
import 'game/haptics.dart';
import 'game/saved_game_store.dart';
import 'game/sound_player.dart';
import 'game/sound_preference_store.dart';
import 'ui/game_page.dart';
import 'ui/app_theme.dart';

/// Root widget: owns theming and hands the game its storage.
class TwentyFortyEightApp extends StatelessWidget {
  TwentyFortyEightApp({
    required this.bestScoreStore,
    SoundPlayer? soundPlayer,
    SoundPreferenceStore? soundPreferenceStore,
    DifficultyStore? difficultyStore,
    SavedGameStore? savedGameStore,
    DailyBestStore? dailyBestStore,
    Haptics? haptics,
    this.initialBoard,
    super.key,
  })  : soundPlayer = soundPlayer ?? const SilentSoundPlayer(),
        soundPreferenceStore =
            soundPreferenceStore ?? InMemorySoundPreferenceStore(),
        difficultyStore = difficultyStore ?? InMemoryDifficultyStore(),
        savedGameStore = savedGameStore ?? InMemorySavedGameStore(),
        dailyBestStore = dailyBestStore ?? InMemoryDailyBestStore(),
        haptics = haptics ?? const SilentHaptics();

  /// Injected rather than built here, so tests can supply an in-memory store.
  final BestScoreStore bestScoreStore;

  /// Silent by default: a widget test should not try to open an audio device.
  final SoundPlayer soundPlayer;
  final SoundPreferenceStore soundPreferenceStore;
  final DifficultyStore difficultyStore;
  final SavedGameStore savedGameStore;
  final DailyBestStore dailyBestStore;

  /// Silent by default: a widget test should not shake a phantom device.
  final Haptics haptics;

  /// Opening position, instead of a random deal. See [GamePage.initialBoard].
  final Board? initialBoard;

  /// The real app: persistent storage and real audio.
  factory TwentyFortyEightApp.withPersistentStore() => TwentyFortyEightApp(
        bestScoreStore: SharedPreferencesBestScoreStore(),
        soundPlayer: AudioPlayersSoundPlayer(),
        soundPreferenceStore: SharedPreferencesSoundPreferenceStore(),
        difficultyStore: SharedPreferencesDifficultyStore(),
        savedGameStore: SharedPreferencesSavedGameStore(),
        dailyBestStore: SharedPreferencesDailyBestStore(),
        haptics: const SystemHaptics(),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '2048',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppTheme.accent,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: AppTheme.background,
        useMaterial3: true,
      ),
      home: GamePage(
        bestScoreStore: bestScoreStore,
        soundPlayer: soundPlayer,
        soundPreferenceStore: soundPreferenceStore,
        difficultyStore: difficultyStore,
        savedGameStore: savedGameStore,
        dailyBestStore: dailyBestStore,
        haptics: haptics,
        initialBoard: initialBoard,
      ),
    );
  }
}
