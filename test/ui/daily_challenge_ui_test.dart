import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/daily_best_store.dart';
import 'package:twenty_forty_eight/game/daily_challenge.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/ui/board_view.dart';
import 'package:twenty_forty_eight/ui/daily_label.dart';

Future<void> pumpHome(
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

Future<void> startDaily(WidgetTester tester) async {
  await tester.tap(find.text('Daily challenge'));
  await tester.pumpAndSettle();
}

Future<void> backToMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back to the menu'));
  await tester.pumpAndSettle();
}

SavedGame freeGame({int score = 1234}) => SavedGame(
      board: Board.fromValues(<List<int>>[
        <int>[64, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]),
      score: score,
    );

void main() {
  group('Starting the daily challenge from the menu', () {
    testWidgets('names the day being played', (WidgetTester tester) async {
      await pumpHome(tester);

      await startDaily(tester);

      final DailyChallenge today = DailyChallenge.on(DateTime.now());
      expect(
        find.text('Daily · ${describeChallengeDay(today)}'),
        findsOneWidget,
      );
      expect(find.text('Swipe to move'), findsNothing);
    });

    testWidgets("renames the record, since it is only today's",
        (WidgetTester tester) async {
      await pumpHome(tester);

      await startDaily(tester);

      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('BEST'), findsNothing);
    });

    testWidgets("shows today's stored best", (WidgetTester tester) async {
      final InMemoryDailyBestStore store = InMemoryDailyBestStore();
      await store.save(DailyChallenge.on(DateTime.now()).key, 4242);
      await pumpHome(tester, dailyBestStore: store);

      await startDaily(tester);

      expect(find.text('4242'), findsWidgets);
    });

    testWidgets('deals the board the challenge pins, whatever is selected',
        (WidgetTester tester) async {
      await pumpHome(tester);

      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();
      await startDaily(tester);

      final BoardView view = tester.widget<BoardView>(find.byType(BoardView));
      expect(view.board.size, DailyChallenge.boardSize);
    });
  });

  group('Leaving the challenge', () {
    testWidgets('hands the free game back, untouched',
        (WidgetTester tester) async {
      final InMemorySavedGameStore saves = InMemorySavedGameStore();
      await saves.save(freeGame(score: 1234));
      await pumpHome(tester, savedGameStore: saves);

      await startDaily(tester);
      expect(find.text('1234'), findsNothing);
      await backToMenu(tester);

      // The menu offers the free game again, at the score it was left on:
      // a daily run is never written over it.
      expect(find.textContaining('1234'), findsWidgets);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('1234'), findsOneWidget);
      expect(find.text('BEST'), findsOneWidget);
    });
  });
}
