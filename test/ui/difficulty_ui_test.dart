import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/difficulty_store.dart';
import 'package:twenty_forty_eight/ui/board_view.dart';
import 'package:twenty_forty_eight/ui/difficulty_selector.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

/// Opens the app on its home screen, where the setup controls live.
Future<void> pumpHome(
  WidgetTester tester, {
  DifficultyStore? difficultyStore,
  BestScoreStore? bestScoreStore,
}) async {
  await tester.pumpWidget(TwentyFortyEightApp(
    bestScoreStore: bestScoreStore ?? InMemoryBestScoreStore(),
    difficultyStore: difficultyStore ?? InMemoryDifficultyStore(),
  ));
  await tester.pumpAndSettle();
}

Future<void> tapNewGame(WidgetTester tester) async {
  await tester.tap(find.text('New game'));
  await tester.pumpAndSettle();
}

/// Values of the tiles currently drawn.
List<int> renderedValues(WidgetTester tester) => tester
    .widgetList<TileView>(find.byType(TileView))
    .map((TileView view) => view.tile.value)
    .toList();

void main() {
  group('Difficulty selector', () {
    testWidgets('offers every level on the home screen',
        (WidgetTester tester) async {
      await pumpHome(tester);

      expect(find.byType(DifficultySelector), findsOneWidget);
      for (final Difficulty difficulty in Difficulty.values) {
        expect(find.text(difficulty.label), findsOneWidget);
      }
    });

    testWidgets('starts on classic, the original rules',
        (WidgetTester tester) async {
      await pumpHome(tester);

      final DifficultySelector selector =
          tester.widget<DifficultySelector>(find.byType(DifficultySelector));
      expect(selector.selected, Difficulty.classic);
    });

    testWidgets('picking a level deals the new game at that level',
        (WidgetTester tester) async {
      final InMemoryDifficultyStore store = InMemoryDifficultyStore();
      await pumpHome(tester, difficultyStore: store);

      await tester.tap(find.text('Easy'));
      await tester.pumpAndSettle();
      await tapNewGame(tester);

      // Easy deals 2s only, so a board just dealt on easy cannot hold a 4.
      expect(renderedValues(tester), everyElement(2));
      expect(await store.load(), Difficulty.easy);
    });

    testWidgets('opens on the stored level', (WidgetTester tester) async {
      await pumpHome(
        tester,
        difficultyStore: InMemoryDifficultyStore(Difficulty.hard),
      );

      final DifficultySelector selector =
          tester.widget<DifficultySelector>(find.byType(DifficultySelector));
      expect(selector.selected, Difficulty.hard);
    });

    testWidgets('shows the best score kept for that level',
        (WidgetTester tester) async {
      final BestScoreStore store = InMemoryBestScoreStore();
      await store.save(4, Difficulty.hard, 4242);
      await pumpHome(tester, bestScoreStore: store);

      await tester.tap(find.text('Hard'));
      await tester.pumpAndSettle();

      expect(find.text('4242'), findsOneWidget);
    });
  });

  group('Board size selector', () {
    testWidgets('offers 4x4, 5x5 and 6x6', (WidgetTester tester) async {
      await pumpHome(tester);

      expect(find.text('4×4'), findsOneWidget);
      expect(find.text('5×5'), findsOneWidget);
      expect(find.text('6×6'), findsOneWidget);
    });

    testWidgets('picking 6x6 deals the new game at that size',
        (WidgetTester tester) async {
      await pumpHome(tester);

      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();
      await tapNewGame(tester);

      final BoardView view = tester.widget<BoardView>(find.byType(BoardView));
      expect(view.board.size, 6);
    });
  });

  group('Home screen layout', () {
    testWidgets('fits on a narrow phone without overflowing',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(640, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHome(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('fits in landscape without overflowing',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 700);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHome(tester);

      expect(tester.takeException(), isNull);
    });
  });
}
