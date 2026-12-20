import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/app.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/move_result.dart';
import 'package:twenty_forty_eight/ui/board_drag.dart';
import 'package:twenty_forty_eight/ui/board_view.dart';
import 'package:twenty_forty_eight/ui/tile_view.dart';

/// One tile in the top-left corner: it can travel right and down, and
/// nothing at all left or up.
final Board loneTile = Board.fromValues(<List<int>>[
  <int>[2, 0, 0, 0],
  <int>[0, 0, 0, 0],
  <int>[0, 0, 0, 0],
  <int>[0, 0, 0, 0],
]);

Future<void> pumpGame(WidgetTester tester, {Board? initialBoard}) async {
  await tester.pumpWidget(TwentyFortyEightApp(
    bestScoreStore: InMemoryBestScoreStore(),
    initialBoard: initialBoard ?? loneTile,
  ));
  await tester.pumpAndSettle();
}

/// Where the first drawn tile sits on screen.
double tileX(WidgetTester tester) =>
    tester.getTopLeft(find.byType(TileView).first).dx;

double tileY(WidgetTester tester) =>
    tester.getTopLeft(find.byType(TileView).first).dy;

List<List<int>> boardValues(WidgetTester tester) =>
    tester.widget<BoardView>(find.byType(BoardView)).board.toValues();

/// Presses on the board and drags, in steps, without letting go.
Future<TestGesture> dragBy(WidgetTester tester, Offset total) async {
  final TestGesture gesture =
      await tester.startGesture(tester.getCenter(find.byType(BoardView)));
  // Past the touch slop first, so the recognizer is already following the
  // finger when the measured part of the drag begins.
  await gesture.moveBy(Offset(
    total.dx.sign * kDragSlopDefault,
    total.dy.sign * kDragSlopDefault,
  ));
  await tester.pump();
  await gesture.moveBy(total);
  await tester.pump();
  return gesture;
}

void main() {
  group('Dragging the board', () {
    testWidgets('carries the tiles along under the finger',
        (WidgetTester tester) async {
      await pumpGame(tester);
      final double start = tileX(tester);

      await dragBy(tester, const Offset(32, 0));

      final double during = tileX(tester);
      expect(during, greaterThan(start), reason: 'the tile should follow');
      expect(boardValues(tester), loneTile.toValues(),
          reason: 'nothing is committed until the finger lifts');
    });

    testWidgets('moves the tiles further the further the finger goes',
        (WidgetTester tester) async {
      await pumpGame(tester);
      final double start = tileX(tester);

      final TestGesture gesture = await dragBy(tester, const Offset(16, 0));
      final double quarterWay = tileX(tester);
      await gesture.moveBy(const Offset(16, 0));
      await tester.pump();
      final double halfWay = tileX(tester);

      expect(quarterWay, greaterThan(start));
      expect(halfWay, greaterThan(quarterWay));
    });

    testWidgets('follows the finger back when it reverses',
        (WidgetTester tester) async {
      await pumpGame(tester);
      final double start = tileX(tester);

      final TestGesture gesture = await dragBy(tester, const Offset(32, 0));
      final double out = tileX(tester);
      await gesture.moveBy(const Offset(-24, 0));
      await tester.pump();

      expect(tileX(tester), lessThan(out));
      expect(tileX(tester), greaterThanOrEqualTo(start));
    });

    testWidgets('plays the move when the finger lets go past the threshold',
        (WidgetTester tester) async {
      await pumpGame(tester);

      final TestGesture gesture = await dragBy(tester, const Offset(60, 0));
      await gesture.up();
      await tester.pumpAndSettle();

      // The lone tile slid to the far right, and a new one was dealt.
      expect(boardValues(tester)[0][3], 2);
      expect(boardValues(tester)[0][0], 0);
    });

    testWidgets('puts the tiles back when the finger lets go too early',
        (WidgetTester tester) async {
      await pumpGame(tester);
      final double start = tileX(tester);

      final TestGesture gesture = await dragBy(tester, const Offset(4, 0));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(boardValues(tester), loneTile.toValues());
      expect(tileX(tester), moreOrLessEquals(start, epsilon: 0.5),
          reason: 'the tile should settle back where it started');
    });

    testWidgets('still plays a quick flick, the way it always did',
        (WidgetTester tester) async {
      await pumpGame(tester);

      await tester.fling(find.byType(BoardView), const Offset(0, 60), 1200);
      await tester.pumpAndSettle();

      // Flicked down: the tile is on the bottom row.
      expect(boardValues(tester)[3][0], 2);
    });

    testWidgets('refuses to budge towards a wall', (WidgetTester tester) async {
      await pumpGame(tester);
      final double start = tileX(tester);

      final TestGesture gesture = await dragBy(tester, const Offset(-60, 0));
      final double during = tileX(tester);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(during, moreOrLessEquals(start, epsilon: 0.5),
          reason: 'there is nowhere for the tile to go');
      expect(boardValues(tester), loneTile.toValues());
    });

    testWidgets('ignores the finger once the game is over',
        (WidgetTester tester) async {
      await pumpGame(
        tester,
        initialBoard: Board.fromValues(<List<int>>[
          <int>[2, 4, 2, 4],
          <int>[4, 2, 4, 2],
          <int>[2, 4, 2, 4],
          <int>[4, 2, 4, 2],
        ]),
      );
      final double start = tileY(tester);

      final TestGesture gesture = await dragBy(tester, const Offset(0, 60));
      expect(tileY(tester), moreOrLessEquals(start, epsilon: 0.5));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(boardValues(tester)[0][0], 2);
    });
  });

  group('BoardDragTracker', () {
    const List<TileMovement> aLegalMove = <TileMovement>[
      TileMovement(tileId: 1, value: 2, from: 0, to: 3),
    ];

    BoardDragTracker trackerFor(List<TileMovement> movements) =>
        BoardDragTracker(
          vsync: const TestVSync(),
          previewMove: (Direction _) => movements,
        );

    test('holds the numbers that decide how the gesture feels', () {
      // Pinned here because they are easy to change without noticing, and
      // nothing else would complain.
      expect(BoardDragTracker.fullSlideDistance, 64);
      expect(BoardDragTracker.commitFraction, 0.4);
      expect(BoardDragTracker.flickVelocity, 100);
    });

    test('plays a short drag released fast', () {
      // The widget tests cannot reach this path: Flutter declines to call a
      // very short swipe a fling at all and reports its velocity as zero.
      // The rule still has to be right for the flicks it does report.
      final BoardDragTracker tracker = trackerFor(aLegalMove);
      tracker.start();
      tracker.update(10, isHorizontal: true);
      expect(
          tracker.preview!.progress, lessThan(BoardDragTracker.commitFraction));

      expect(tracker.release(1200), Direction.right);
      addTearDown(tracker.dispose);
    });

    test('leaves the same short drag alone when it is released slowly', () {
      final BoardDragTracker tracker = trackerFor(aLegalMove);
      tracker.start();
      tracker.update(10, isHorizontal: true);

      expect(tracker.release(10), isNull);
      addTearDown(tracker.dispose);
    });

    test('turns the move around when the finger crosses back over the start',
        () {
      final BoardDragTracker tracker = trackerFor(aLegalMove);
      tracker.start();
      tracker.update(30, isHorizontal: true);
      expect(tracker.preview!.direction, Direction.right);

      tracker.update(-60, isHorizontal: true);

      expect(tracker.preview!.direction, Direction.left);
      expect(tracker.preview!.progress, closeTo(30 / 64, 0.001));
      addTearDown(tracker.dispose);
    });

    test('offers no preview before the finger has moved', () {
      final BoardDragTracker tracker = trackerFor(aLegalMove);
      tracker.start();

      expect(tracker.preview, isNull);
      expect(tracker.release(0), isNull);
      addTearDown(tracker.dispose);
    });

    test('marks a preview blocked when the board cannot move that way', () {
      final BoardDragTracker tracker = trackerFor(const <TileMovement>[]);
      tracker.start();
      tracker.update(40, isHorizontal: true);

      expect(tracker.preview!.isBlocked, isTrue);
      // Still handed back, so the game can refuse it out loud.
      expect(tracker.release(0), Direction.right);
      addTearDown(tracker.dispose);
    });
  });
}
