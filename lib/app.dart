import 'package:flutter/material.dart';

import 'data/audio_players_sound_player.dart';
import 'data/shared_preferences_best_score_store.dart';
import 'data/shared_preferences_difficulty_store.dart';
import 'data/shared_preferences_sound_preference_store.dart';
import 'game/best_score_store.dart';
import 'game/board.dart';
import 'game/difficulty_store.dart';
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
    this.initialBoard,
    super.key,
  })  : soundPlayer = soundPlayer ?? const SilentSoundPlayer(),
        soundPreferenceStore =
            soundPreferenceStore ?? InMemorySoundPreferenceStore(),
        difficultyStore = difficultyStore ?? InMemoryDifficultyStore();

  /// Injected rather than built here, so tests can supply an in-memory store.
  final BestScoreStore bestScoreStore;

  /// Silent by default: a widget test should not try to open an audio device.
  final SoundPlayer soundPlayer;
  final SoundPreferenceStore soundPreferenceStore;
  final DifficultyStore difficultyStore;

  /// Opening position, instead of a random deal. See [GamePage.initialBoard].
  final Board? initialBoard;

  /// The real app: persistent storage and real audio.
  factory TwentyFortyEightApp.withPersistentStore() => TwentyFortyEightApp(
        bestScoreStore: SharedPreferencesBestScoreStore(),
        soundPlayer: AudioPlayersSoundPlayer(),
        soundPreferenceStore: SharedPreferencesSoundPreferenceStore(),
        difficultyStore: SharedPreferencesDifficultyStore(),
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
        initialBoard: initialBoard,
      ),
    );
  }
}
