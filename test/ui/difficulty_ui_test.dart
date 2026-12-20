import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/difficulty_store.dart';
import 'package:twenty_forty_eight/ui/difficulty_selector.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

Future<void> pumpGame(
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

/// Values of the tiles currently drawn.
List<int> renderedValues(WidgetTester tester) => tester
    .widgetList<TileView>(find.byType(TileView))
    .map((TileView view) => view.tile.value)
    .toList();

void main() {
  group('Difficulty selector', () {
    testWidgets('offers all three levels', (WidgetTester tester) async {
      await pumpGame(tester);

      expect(find.byType(DifficultySelector), findsOneWidget);
      for (final Difficulty difficulty in Difficulty.values) {
        expect(find.text(difficulty.label), findsOneWidget);
      }
    });

    testWidgets('starts on classic, the original rules',
        (WidgetTester tester) async {
      await pumpGame(tester);

      final DifficultySelector selector =
          tester.widget<DifficultySelector>(find.byType(DifficultySelector));
      expect(selector.selected, Difficulty.classic);
    });

    testWidgets('picking a level deals a fresh board at that level',
        (WidgetTester tester) async {
      final InMemoryDifficultyStore store = InMemoryDifficultyStore();
      await pumpGame(tester, difficultyStore: store);

      await tester.tap(find.text('Easy'));
      await tester.pumpAndSettle();

      final DifficultySelector selector =
          tester.widget<DifficultySelector>(find.byType(DifficultySelector));
      expect(selector.selected, Difficulty.easy);
      expect(await store.load(), Difficulty.easy);
      // Easy deals 2s only, so a board just dealt on easy cannot hold a 4.
      expect(renderedValues(tester), everyElement(2));
    });

    testWidgets('opens on the stored level', (WidgetTester tester) async {
      await pumpGame(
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
      await pumpGame(tester, bestScoreStore: store);

      await tester.tap(find.text('Hard'));
      await tester.pumpAndSettle();

      expect(find.text('4242'), findsOneWidget);
    });
  });

  group('Setup controls layout', () {
    testWidgets('fits on a narrow phone without overflowing',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(640, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpGame(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('fits in landscape without overflowing',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 700);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpGame(tester);

      expect(tester.takeException(), isNull);
    });
  });
}
