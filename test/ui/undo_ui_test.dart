import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';
import 'package:twenty_forty_eight/ui/undo_button.dart';

const List<int> emptyRow = <int>[0, 0, 0, 0];

Future<void> pumpGame(WidgetTester tester) async {
  await tester.pumpWidget(TwentyFortyEightApp(
    bestScoreStore: InMemoryBestScoreStore(),
    initialBoard: Board.fromValues(<List<int>>[
      <int>[2, 2, 0, 0],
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
    .toList()
  ..sort();

bool isEnabled(WidgetTester tester) =>
    tester.widget<UndoButton>(find.byType(UndoButton)).onUndo != null;

void main() {
  testWidgets('the undo control is there but dead before any move',
      (WidgetTester tester) async {
    await pumpGame(tester);

    expect(find.byType(UndoButton), findsOneWidget);
    expect(isEnabled(tester), isFalse);
  });

  testWidgets('it comes alive once a move has been made',
      (WidgetTester tester) async {
    await pumpGame(tester);

    await swipeLeft(tester);

    expect(isEnabled(tester), isTrue);
  });

  testWidgets('tapping it puts the board and score back',
      (WidgetTester tester) async {
    await pumpGame(tester);
    final List<int> before = renderedValues(tester);
    await swipeLeft(tester);
    expect(find.text('4'), findsWidgets);

    await tester.tap(find.byType(UndoButton));
    await tester.pumpAndSettle();

    expect(renderedValues(tester), before);
    expect(find.text('0'), findsWidgets);
  });

  testWidgets('it goes dead again after being used',
      (WidgetTester tester) async {
    await pumpGame(tester);
    await swipeLeft(tester);

    await tester.tap(find.byType(UndoButton));
    await tester.pumpAndSettle();

    expect(isEnabled(tester), isFalse);
  });

  testWidgets('a screen reader is told what it does',
      (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpGame(tester);
    await swipeLeft(tester);

    expect(find.bySemanticsLabel('Undo the last move'), findsOneWidget);
    semantics.dispose();
  });
}
