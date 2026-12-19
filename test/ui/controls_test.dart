import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/ui/board_view.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

Future<void> pumpGame(
  WidgetTester tester, {
  Board? board,
  BestScoreStore? store,
  bool accessibleNavigation = false,
}) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(accessibleNavigation: accessibleNavigation),
      child: TwentyFortyEightApp(
        bestScoreStore: store ?? InMemoryBestScoreStore(),
        initialBoard: board,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<int> tileValues(WidgetTester tester) => tester
    .widgetList<TileView>(find.byType(TileView))
    .map((TileView view) => view.tile.value)
    .toList();

void main() {
  group('Direction pad', () {
    testWidgets('stays hidden on a phone, where swiping is the control',
        (WidgetTester tester) async {
      await pumpGame(tester);

      expect(find.byTooltip('Move left'), findsNothing);
    });

    testWidgets('appears under a screen reader, which swallows swipes',
        (WidgetTester tester) async {
      await pumpGame(tester, accessibleNavigation: true);

      for (final String label in <String>[
        'Move up',
        'Move down',
        'Move left',
        'Move right',
      ]) {
        expect(find.byTooltip(label), findsOneWidget);
      }
    });

    testWidgets('appears on desktop, where there is nothing to swipe with',
        (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      await pumpGame(tester);

      expect(find.byTooltip('Move left'), findsOneWidget);
    });

    testWidgets('a button press moves the tiles', (WidgetTester tester) async {
      await pumpGame(
        tester,
        accessibleNavigation: true,
        board: Board.fromValues(<List<int>>[
          <int>[2, 2, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
        ]),
      );

      await tester.tap(find.byTooltip('Move left'));
      await tester.pumpAndSettle();

      // The pair merged into a 4, and a new tile joined it.
      expect(tileValues(tester), contains(4));
    });
  });

  group('Board size selector', () {
    testWidgets('offers 4x4, 5x5 and 6x6', (WidgetTester tester) async {
      await pumpGame(tester);

      expect(find.text('4×4'), findsOneWidget);
      expect(find.text('5×5'), findsOneWidget);
      expect(find.text('6×6'), findsOneWidget);
    });

    testWidgets('picking 6x6 rebuilds the board at that size',
        (WidgetTester tester) async {
      await pumpGame(tester);

      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();

      final BoardView view = tester.widget<BoardView>(find.byType(BoardView));
      expect(view.board.size, 6);
    });
  });
}
