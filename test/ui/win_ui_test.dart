import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/ui/board_view.dart';
import 'package:twenty_forty_eight/ui/outcome_overlay.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

const List<int> emptyRow = <int>[0, 0, 0, 0];

/// Opens a game one left-swipe away from building the winning tile.
Future<void> pumpAlmostWon(WidgetTester tester) async {
  await tester.pumpWidget(TwentyFortyEightApp(
    bestScoreStore: InMemoryBestScoreStore(),
    initialBoard: Board.fromValues(<List<int>>[
      <int>[1024, 1024, 0, 0],
      emptyRow,
      emptyRow,
      emptyRow,
    ]),
  ));
  await tester.pumpAndSettle();
}

Future<void> swipeLeft(WidgetTester tester) async {
  await tester.fling(find.byType(Scaffold), const Offset(-200, 0), 1000);
  await tester.pumpAndSettle();
}

List<int> renderedValues(WidgetTester tester) => tester
    .widgetList<TileView>(find.byType(TileView))
    .map((TileView view) => view.tile.value)
    .toList();

void main() {
  group('Winning', () {
    testWidgets('is announced when the target tile is built',
        (WidgetTester tester) async {
      await pumpAlmostWon(tester);
      expect(find.byType(WinOverlay), findsNothing);

      await swipeLeft(tester);

      expect(find.byType(WinOverlay), findsOneWidget);
      expect(find.text('You win!'), findsOneWidget);
    });

    testWidgets('leaves the winning board visible behind the message',
        (WidgetTester tester) async {
      await pumpAlmostWon(tester);

      await swipeLeft(tester);

      expect(find.byType(BoardView), findsOneWidget);
      expect(renderedValues(tester), contains(2048));
    });

    testWidgets('announces itself to a screen reader',
        (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpAlmostWon(tester);

      await swipeLeft(tester);

      expect(
        find.bySemanticsLabel(RegExp('You win')),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('Keep going', () {
    testWidgets('clears the message and keeps the board',
        (WidgetTester tester) async {
      await pumpAlmostWon(tester);
      await swipeLeft(tester);

      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();

      expect(find.byType(WinOverlay), findsNothing);
      expect(renderedValues(tester), contains(2048));
    });

    testWidgets('does not announce a second win', (WidgetTester tester) async {
      await pumpAlmostWon(tester);
      await swipeLeft(tester);
      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();

      await swipeLeft(tester);
      await swipeLeft(tester);

      expect(find.byType(WinOverlay), findsNothing);
    });
  });

  testWidgets('a swipe behind the message does not move the board',
      (WidgetTester tester) async {
    await pumpAlmostWon(tester);
    await swipeLeft(tester);
    final List<int> won = renderedValues(tester)..sort();

    await swipeLeft(tester);

    expect(renderedValues(tester)..sort(), won);
    expect(find.byType(WinOverlay), findsOneWidget);
  });

  testWidgets('New game starts over from the win screen',
      (WidgetTester tester) async {
    await pumpAlmostWon(tester);
    await swipeLeft(tester);

    await tester.tap(find.text('New game').last);
    await tester.pumpAndSettle();

    expect(find.byType(WinOverlay), findsNothing);
    expect(renderedValues(tester), isNot(contains(2048)));
  });
}
