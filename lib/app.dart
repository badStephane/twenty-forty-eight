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
import 'game/game_start.dart';
import 'game/saved_game_store.dart';
import 'game/sound_player.dart';
import 'game/sound_preference_store.dart';
import 'ui/game_page.dart';
import 'splash/splash_screen.dart';
import 'ui/home_page.dart';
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
    this.showSplash = false,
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
  ///
  /// Supplying one also skips the home screen: a caller that has dealt the
  /// board itself means to play it, not to be asked what to play. That is
  /// how the widget tests open straight onto a known position.
  final Board? initialBoard;

  /// Whether to open on the animated logo before the home screen.
  ///
  /// Off by default, so widget tests start on the home screen without
  /// sitting through two seconds of animation; the real app turns it on.
  final bool showSplash;

  /// The real app: persistent storage and real audio.
  factory TwentyFortyEightApp.withPersistentStore() => TwentyFortyEightApp(
        bestScoreStore: SharedPreferencesBestScoreStore(),
        soundPlayer: AudioPlayersSoundPlayer(),
        soundPreferenceStore: SharedPreferencesSoundPreferenceStore(),
        difficultyStore: SharedPreferencesDifficultyStore(),
        savedGameStore: SharedPreferencesSavedGameStore(),
        dailyBestStore: SharedPreferencesDailyBestStore(),
        haptics: const SystemHaptics(),
        showSplash: true,
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '2048',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppTheme.accent,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppTheme.background,
        useMaterial3: true,
      ),
      home: initialBoard != null
          ? _gamePage(const GameStart.resume())
          : showSplash
              ? SplashScreen(next: _home())
              : _home(),
    );
  }

  /// Builder, so the callback gets a context below the navigator this
  /// MaterialApp is about to build.
  Widget _home() => Builder(
        builder: (BuildContext context) => HomePage(
          savedGameStore: savedGameStore,
          bestScoreStore: bestScoreStore,
          difficultyStore: difficultyStore,
          dailyBestStore: dailyBestStore,
          onPlay: (GameStart intent) => _play(context, intent),
        ),
      );

  /// Opens the chosen game, and returns when the player comes back — which
  /// is the home screen's cue to re-read the save and the records.
  Future<void> _play(BuildContext context, GameStart intent) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) => _gamePage(intent),
    ));
  }

  GamePage _gamePage(GameStart intent) => GamePage(
        bestScoreStore: bestScoreStore,
        soundPlayer: soundPlayer,
        soundPreferenceStore: soundPreferenceStore,
        difficultyStore: difficultyStore,
        savedGameStore: savedGameStore,
        dailyBestStore: dailyBestStore,
        haptics: haptics,
        start: intent,
        initialBoard: initialBoard,
      );
}
