import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/daily_best_store.dart';
import 'package:twenty_forty_eight/game/daily_challenge.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/ui/board_size_selector.dart';
import 'package:twenty_forty_eight/ui/daily_challenge_toggle.dart';
import 'package:twenty_forty_eight/ui/difficulty_selector.dart';

Future<void> pumpGame(
  WidgetTester tester, {
  DailyBestStore? dailyBestStore,
  SavedGameStore? savedGameStore,
}) async {
  await tester.pumpWidget(TwentyFortyEightApp(
    bestScoreStore: InMemoryBestScoreStore(),
    dailyBestStore: dailyBestStore ?? InMemoryDailyBestStore(),
    savedGameStore: savedGameStore ?? InMemorySavedGameStore(),
  ));
  await tester.pumpAndSettle();
}

Future<void> tapDaily(WidgetTester tester) async {
  await tester.tap(find.byType(DailyChallengeToggle));
  await tester.pumpAndSettle();
}

bool isSizeSelectorEnabled(WidgetTester tester) =>
    tester
        .widget<BoardSizeSelector>(find.byType(BoardSizeSelector))
        .onChanged !=
    null;

bool isLevelSelectorEnabled(WidgetTester tester) =>
    tester
        .widget<DifficultySelector>(find.byType(DifficultySelector))
        .onChanged !=
    null;

void main() {
  group('Daily challenge toggle', () {
    testWidgets('is offered, and off to begin with',
        (WidgetTester tester) async {
      await pumpGame(tester);

      final DailyChallengeToggle toggle = tester
          .widget<DailyChallengeToggle>(find.byType(DailyChallengeToggle));
      expect(toggle.isPlayingDaily, isFalse);
      expect(find.text('BEST'), findsOneWidget);
    });

    testWidgets('names the day being played once turned on',
        (WidgetTester tester) async {
      await pumpGame(tester);

      await tapDaily(tester);

      final DailyChallenge today = DailyChallenge.on(DateTime.now());
      expect(
        find.text('Daily · ${DailyChallengeToggle.describe(today)}'),
        findsOneWidget,
      );
      expect(find.text('Swipe to move'), findsNothing);
    });

    testWidgets("renames the record, since it is only today's",
        (WidgetTester tester) async {
      await pumpGame(tester);

      await tapDaily(tester);

      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('BEST'), findsNothing);
    });

    testWidgets("shows today's stored best", (WidgetTester tester) async {
      final InMemoryDailyBestStore store = InMemoryDailyBestStore();
      await store.save(DailyChallenge.on(DateTime.now()).key, 4242);
      await pumpGame(tester, dailyBestStore: store);

      await tapDaily(tester);

      expect(find.text('4242'), findsOneWidget);
    });

    testWidgets('greys out the size and level, which the challenge pins',
        (WidgetTester tester) async {
      await pumpGame(tester);
      expect(isSizeSelectorEnabled(tester), isTrue);
      expect(isLevelSelectorEnabled(tester), isTrue);

      await tapDaily(tester);

      expect(isSizeSelectorEnabled(tester), isFalse);
      expect(isLevelSelectorEnabled(tester), isFalse);
      // Greyed out, not gone: a control that vanishes reads as a bug.
      expect(find.byType(BoardSizeSelector), findsOneWidget);
      expect(find.byType(DifficultySelector), findsOneWidget);
    });

    testWidgets('hands the free game back when turned off again',
        (WidgetTester tester) async {
      final InMemorySavedGameStore saves = InMemorySavedGameStore();
      await saves.save(SavedGame(
        board: Board.fromValues(<List<int>>[
          <int>[64, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
        ]),
        score: 1234,
      ));
      await pumpGame(tester, savedGameStore: saves);
      expect(find.text('1234'), findsOneWidget);

      await tapDaily(tester);
      expect(find.text('1234'), findsNothing);
      await tapDaily(tester);

      expect(find.text('1234'), findsOneWidget);
      expect(find.text('BEST'), findsOneWidget);
      expect(isSizeSelectorEnabled(tester), isTrue);
    });
  });
}
