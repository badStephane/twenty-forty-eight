import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/ui/board_view.dart';
import 'package:twenty_forty_eight/ui/milestone_celebration.dart';
import 'package:twenty_forty_eight/ui/next_goal_indicator.dart';

const List<int> emptyRow = <int>[0, 0, 0, 0];

Future<void> pumpGame(WidgetTester tester, Board board) async {
  await tester.pumpWidget(TwentyFortyEightApp(
    bestScoreStore: InMemoryBestScoreStore(),
    initialBoard: board,
  ));
  await tester.pumpAndSettle();
}

/// Swipes left far enough to commit the move.
Future<void> swipeLeft(WidgetTester tester) async {
  await tester.fling(find.byType(BoardView), const Offset(-120, 0), 1200);
  await tester.pump();
}

NextGoalIndicator goal(WidgetTester tester) =>
    tester.widget<NextGoalIndicator>(find.byType(NextGoalIndicator));

Board twoSixtyFours() => Board.fromValues(<List<int>>[
      <int>[64, 64, 0, 0],
      emptyRow,
      emptyRow,
      emptyRow,
    ]);

void main() {
  group('The next goal indicator', () {
    testWidgets('shows the best tile and the one above it',
        (WidgetTester tester) async {
      await pumpGame(tester, twoSixtyFours());

      expect(goal(tester).highestTile, 64);
      expect(goal(tester).nextGoal, 128);
      expect(find.text('128'), findsOneWidget,
          reason: 'the target is named before it is earned');
    });

    testWidgets('steps up a rung when the goal is met',
        (WidgetTester tester) async {
      await pumpGame(tester, twoSixtyFours());

      await swipeLeft(tester);
      await tester.pumpAndSettle();

      expect(goal(tester).highestTile, 128);
      expect(goal(tester).nextGoal, 256);
    });

    testWidgets('names both tiles for a screen reader',
        (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpGame(tester, twoSixtyFours());

      expect(
        find.bySemanticsLabel('Best tile 64. Next goal 128.'),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('The celebration', () {
    testWidgets('throws a party for a new best tile',
        (WidgetTester tester) async {
      await pumpGame(tester, twoSixtyFours());
      expect(find.byType(MilestoneCelebration), findsNothing);

      await swipeLeft(tester);

      expect(find.byType(MilestoneCelebration), findsOneWidget);
      expect(find.text('128!'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('clears itself away without being dismissed',
        (WidgetTester tester) async {
      await pumpGame(tester, twoSixtyFours());
      await swipeLeft(tester);

      await tester.pump(MilestoneCelebration.duration);
      await tester.pumpAndSettle();

      // Still mounted until the next move, but faded out of the way.
      final Opacity veil = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(MilestoneCelebration),
          matching: find.byType(Opacity),
        ),
      );
      expect(veil.opacity, moreOrLessEquals(0, epsilon: 0.001));
    });

    testWidgets('lets the next swipe straight through',
        (WidgetTester tester) async {
      await pumpGame(tester, twoSixtyFours());
      await swipeLeft(tester);
      expect(find.byType(MilestoneCelebration), findsOneWidget);

      // Mid-party, a swipe must still play rather than being swallowed.
      await tester.fling(find.byType(BoardView), const Offset(0, 120), 1200);
      await tester.pumpAndSettle();

      expect(find.byType(MilestoneCelebration), findsNothing,
          reason: 'the move cleared the record it was celebrating');
      expect(
        tester.widget<BoardView>(find.byType(BoardView)).board.toValues()[3],
        isNot(emptyRow),
        reason: 'the swipe pushed the tiles to the bottom row',
      );
    });

    testWidgets('stays quiet for a merge that breaks no record',
        (WidgetTester tester) async {
      await pumpGame(
        tester,
        Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          <int>[256, 0, 0, 0],
          emptyRow,
          emptyRow,
        ]),
      );

      await swipeLeft(tester);
      await tester.pumpAndSettle();

      expect(find.byType(MilestoneCelebration), findsNothing);
    });
  });
}
