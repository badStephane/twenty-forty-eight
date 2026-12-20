import 'package:flutter/material.dart';

import 'data/shared_preferences_best_score_store.dart';
import 'game/best_score_store.dart';
import 'game/board.dart';
import 'ui/game_page.dart';
import 'ui/app_theme.dart';

/// Root widget: owns theming and hands the game its storage.
class TwentyFortyEightApp extends StatelessWidget {
  const TwentyFortyEightApp({
    required this.bestScoreStore,
    this.initialBoard,
    super.key,
  });

  /// Injected rather than built here, so tests can supply an in-memory store.
  final BestScoreStore bestScoreStore;

  /// Opening position, instead of a random deal. See [GamePage.initialBoard].
  final Board? initialBoard;

  factory TwentyFortyEightApp.withPersistentStore() => TwentyFortyEightApp(
        bestScoreStore: SharedPreferencesBestScoreStore(),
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
        initialBoard: initialBoard,
      ),
    );
  }
}
