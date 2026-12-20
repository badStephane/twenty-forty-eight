import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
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
  // With no board supplied the app opens on its home screen, so these tests
  // ask it for a game the way a player would. The size and level selectors
  // live there now, and are covered by the home screen's own tests.
  if (board == null) {
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
  }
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
}
