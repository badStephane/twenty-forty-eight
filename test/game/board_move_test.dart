import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/move_result.dart';

void main() {
  group('Board.move — sliding', () {
    test('slides tiles to the left edge without merging unequal values', () {
      // Arrange
      final Board board = Board.fromValues(<List<int>>[
        <int>[0, 2, 0, 4],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      // Act
      final MoveResult result = board.move(Direction.left);

      // Assert
      expect(result.board.toValues().first, <int>[2, 4, 0, 0]);
      expect(result.gainedScore, 0);
      expect(result.hasChanged, isTrue);
    });

    test('slides tiles to the right edge', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 0, 4, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.right);

      expect(result.board.toValues().first, <int>[0, 0, 2, 4]);
    });

    test('slides tiles up a column', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[0, 0, 0, 0],
        <int>[2, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[4, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.up);

      expect(
        result.board.toValues().map((List<int> row) => row.first).toList(),
        <int>[2, 4, 0, 0],
      );
    });

    test('slides tiles down a column', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[4, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.down);

      expect(
        result.board.toValues().map((List<int> row) => row.first).toList(),
        <int>[0, 0, 2, 4],
      );
    });
  });

  group('Board.move — merging', () {
    test('merges two equal tiles into one of double value and scores it', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 0, 0, 2],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.left);

      expect(result.board.toValues().first, <int>[4, 0, 0, 0]);
      expect(result.gainedScore, 4);
    });

    test('merges a row of four equal tiles into two pairs, not one tile', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 2, 2, 2],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.left);

      expect(result.board.toValues().first, <int>[4, 4, 0, 0]);
      expect(result.gainedScore, 8);
    });

    test('does not merge a tile that was just created by a merge', () {
      // Moving left: the two 2s merge into a 4, which must NOT then merge with
      // the leading 4.
      final Board board = Board.fromValues(<List<int>>[
        <int>[4, 2, 2, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.left);

      expect(result.board.toValues().first, <int>[4, 4, 0, 0]);
      expect(result.gainedScore, 4);
    });

    test('merges the pair nearest the destination edge first', () {
      // Moving right, the two rightmost 2s merge; the leftmost 2 slides.
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 2, 2, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.right);

      expect(result.board.toValues().first, <int>[0, 0, 2, 4]);
      expect(result.gainedScore, 4);
    });

    test('merges within a column when swiping up', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[0, 0, 0, 0],
        <int>[8, 0, 0, 0],
        <int>[8, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.up);

      expect(
        result.board.toValues().map((List<int> row) => row.first).toList(),
        <int>[16, 0, 0, 0],
      );
      expect(result.gainedScore, 16);
    });
  });

  group('Board.move — no-op swipes', () {
    test('reports no change and returns the same board when nothing moves', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
      ]);

      final MoveResult result = board.move(Direction.left);

      expect(result.hasChanged, isFalse);
      expect(result.gainedScore, 0);
      expect(identical(result.board, board), isTrue);
    });

    test('reports a change when tiles merge even though none slide', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 2, 4, 8],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);

      final MoveResult result = board.move(Direction.left);

      expect(result.hasChanged, isTrue);
    });
  });

  group('Board.move — tile identity for animation', () {
    test('keeps the id of the tile nearest the destination edge on merge', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 2, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);
      final int leadingId = board.at(0, 0)!.id;
      final int trailingId = board.at(0, 1)!.id;

      final MoveResult result = board.move(Direction.left);

      expect(result.board.at(0, 0)!.id, leadingId);
      expect(
        result.movements
            .firstWhere((TileMovement m) => m.tileId == trailingId)
            .isAbsorbed,
        isTrue,
      );
      expect(
        result.movements
            .firstWhere((TileMovement m) => m.tileId == leadingId)
            .isMerged,
        isTrue,
      );
    });

    test('records the source and destination cell of a sliding tile', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[0, 0, 0, 2],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
        <int>[0, 0, 0, 0],
      ]);
      final int tileId = board.at(0, 3)!.id;

      final MoveResult result = board.move(Direction.left);

      final TileMovement movement =
          result.movements.firstWhere((TileMovement m) => m.tileId == tileId);
      expect(movement.from, 3);
      expect(movement.to, 0);
      expect(movement.hasMoved, isTrue);
    });
  });

  test('does not mutate the board it was called on', () {
    final Board board = Board.fromValues(<List<int>>[
      <int>[2, 2, 0, 0],
      <int>[0, 0, 0, 0],
      <int>[0, 0, 0, 0],
      <int>[0, 0, 0, 0],
    ]);
    final List<List<int>> before = board.toValues();

    board.move(Direction.left);

    expect(board.toValues(), before);
  });
}
