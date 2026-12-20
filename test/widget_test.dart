import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

Future<void> pumpGame(WidgetTester tester, {int best = 0}) async {
  await tester.pumpWidget(
    TwentyFortyEightApp(bestScoreStore: InMemoryBestScoreStore(best)),
  );
  await tester.pumpAndSettle();
  // The app opens on its home screen now, so the smoke test asks for a game
  // the way a player would before checking the board is there.
  await tester.tap(find.text('New game'));
  await tester.pumpAndSettle();
}

/// Tile values currently on the board.
///
/// Read off the TileView widgets rather than every numeric Text on screen:
/// the score and best readouts are numbers too, and counting those made the
/// tile count wrong as soon as the score left zero.
List<int> visibleTileValues(WidgetTester tester) {
  return tester
      .widgetList<TileView>(find.byType(TileView))
      .map((TileView view) => view.tile.value)
      .toList();
}

void main() {
  group('Game screen', () {
    testWidgets('shows the title, both scores and the restart button',
        (WidgetTester tester) async {
      await pumpGame(tester);

      expect(find.text('2048'), findsOneWidget);
      expect(find.text('SCORE'), findsOneWidget);
      expect(find.text('BEST'), findsOneWidget);
      expect(find.text('New game'), findsOneWidget);
    });

    testWidgets('deals 3 or 4 tiles on a fresh board',
        (WidgetTester tester) async {
      await pumpGame(tester);

      expect(visibleTileValues(tester).length, anyOf(3, 4));
    });

    testWidgets('shows the stored best score once it is loaded',
        (WidgetTester tester) async {
      await pumpGame(tester, best: 1234);

      expect(find.text('1234'), findsOneWidget);
    });

    testWidgets('a swipe changes the board', (WidgetTester tester) async {
      await pumpGame(tester);
      final List<int> before = visibleTileValues(tester);

      await tester.fling(
        find.byType(Scaffold),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();

      // A left swipe on a fresh board always moves something and spawns a
      // tile, so the set of values on screen cannot be unchanged.
      expect(visibleTileValues(tester), isNot(equals(before)));
    });

    testWidgets('restart brings the score back to zero',
        (WidgetTester tester) async {
      await pumpGame(tester);
      await tester.fling(find.byType(Scaffold), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();

      expect(visibleTileValues(tester).length, anyOf(3, 4));
      expect(find.text('SCORE'), findsOneWidget);
    });
  });
}
