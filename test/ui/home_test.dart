import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/daily_best_store.dart';
import 'package:twenty_forty_eight/game/daily_challenge.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/difficulty_store.dart';
import 'package:twenty_forty_eight/game/game_start.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/ui/brand_mark.dart';
import 'package:twenty_forty_eight/ui/home_page.dart';

final DateTime theDay = DateTime(2026, 12, 20);

SavedGame halfPlayedGame({
  int score = 320,
  Difficulty difficulty = Difficulty.hard,
}) =>
    SavedGame(
      board: Board.fromValues(const <List<int>>[
        <int>[8, 0, 0, 4],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]),
      score: score,
      difficulty: difficulty,
      hasWon: false,
    );

/// The intents the home screen handed out, newest last.
late List<GameStart> asked;

Future<void> pumpHome(
  WidgetTester tester, {
  SavedGameStore? savedGames,
  BestScoreStore? bestScores,
  DifficultyStore? difficulties,
  DailyBestStore? dailyBests,
}) async {
  asked = <GameStart>[];
  await tester.pumpWidget(MaterialApp(
    home: HomePage(
      savedGameStore: savedGames ?? InMemorySavedGameStore(),
      bestScoreStore: bestScores ?? InMemoryBestScoreStore(),
      difficultyStore: difficulties ?? InMemoryDifficultyStore(),
      dailyBestStore: dailyBests ?? InMemoryDailyBestStore(),
      clock: () => theDay,
      onPlay: (GameStart intent) async => asked.add(intent),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('Brand', () {
    testWidgets('greets the player with the logo, speed lines included',
        (WidgetTester tester) async {
      await pumpHome(tester);

      final BrandMark mark = tester.widget(find.byType(BrandMark));
      expect(BrandMark.showsSpeedLinesAt(mark.size), isTrue);
      expect(find.bySemanticsLabel('2048 logo'), findsOneWidget);
    });

    testWidgets('leaves the logo out on a phone turned sideways',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 700);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHome(tester);

      expect(find.byType(BrandMark), findsNothing);
      expect(find.text('2048'), findsOneWidget);
    });
  });

  group('Continue', () {
    testWidgets('is offered, with its score, when a game is saved',
        (WidgetTester tester) async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(halfPlayedGame(score: 320));

      await pumpHome(tester, savedGames: saved);

      expect(find.text('Continue'), findsOneWidget);
      expect(find.textContaining('320'), findsWidgets);
    });

    testWidgets('says which game is waiting', (WidgetTester tester) async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(halfPlayedGame(difficulty: Difficulty.hard));

      await pumpHome(tester, savedGames: saved);

      expect(find.textContaining('4×4'), findsWidgets);
      expect(find.textContaining('Hard'), findsWidgets);
    });

    testWidgets('is absent when nothing is saved', (WidgetTester tester) async {
      await pumpHome(tester);

      expect(find.text('Continue'), findsNothing);
    });

    testWidgets('asks to resume, which keeps the board as it was',
        (WidgetTester tester) async {
      final InMemorySavedGameStore saved = InMemorySavedGameStore();
      await saved.save(halfPlayedGame());
      await pumpHome(tester, savedGames: saved);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(asked.single, isA<ResumeSavedGame>());
    });
  });

  group('New game', () {
    testWidgets('deals the size and level chosen here',
        (WidgetTester tester) async {
      await pumpHome(tester);

      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chaos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();

      final FreshGame intent = asked.single as FreshGame;
      expect(intent.boardSize, 6);
      expect(intent.difficulty, Difficulty.chaos);
    });

    testWidgets('opens on the level the player last chose',
        (WidgetTester tester) async {
      await pumpHome(
        tester,
        difficulties: InMemoryDifficultyStore(Difficulty.easy),
      );

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();

      expect((asked.single as FreshGame).difficulty, Difficulty.easy);
    });
  });

  group('Records', () {
    testWidgets('shows the best score for the chosen size and level',
        (WidgetTester tester) async {
      final InMemoryBestScoreStore records = InMemoryBestScoreStore();
      await records.save(4, Difficulty.classic, 1111);
      await records.save(6, Difficulty.classic, 9999);

      await pumpHome(tester, bestScores: records);
      expect(find.textContaining('1111'), findsWidgets);

      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();
      expect(find.textContaining('9999'), findsWidgets);
    });

    testWidgets("shows today's daily record", (WidgetTester tester) async {
      final InMemoryDailyBestStore dailies = InMemoryDailyBestStore();
      await dailies.save(DailyChallenge.on(theDay).key, 2048);

      await pumpHome(tester, dailyBests: dailies);

      expect(find.textContaining('2048'), findsWidgets);
    });
  });

  group('Daily challenge', () {
    testWidgets('asks for the challenge of the day on screen',
        (WidgetTester tester) async {
      await pumpHome(tester);

      await tester.tap(find.text('Daily challenge'));
      await tester.pumpAndSettle();

      expect((asked.single as DailyRun).moment, theDay);
    });
  });

  group('A storage that will not read', () {
    testWidgets('still shows a playable home screen',
        (WidgetTester tester) async {
      await pumpHome(tester, savedGames: _BrokenSavedGameStore());

      expect(find.text('New game'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
    });
  });
}

class _BrokenSavedGameStore implements SavedGameStore {
  @override
  Future<SavedGame?> load() async => throw StateError('no');

  @override
  Future<void> save(SavedGame game) async {}

  @override
  Future<void> clear() async {}
}
