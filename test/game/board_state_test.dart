import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/tile.dart';

void main() {
  group('Board construction', () {
    test('creates an empty board of the requested size', () {
      final Board board = Board.empty(4);

      expect(board.size, 4);
      expect(board.cells.length, 16);
      expect(board.emptyIndices.length, 16);
      expect(board.isFull, isFalse);
    });

    test('throws when asked for a board smaller than 2x2', () {
      expect(() => Board.empty(1), throwsArgumentError);
    });

    test('throws when given non-square values', () {
      expect(
        () => Board.fromValues(<List<int>>[
          <int>[2, 2],
          <int>[2, 2, 2],
        ]),
        throwsArgumentError,
      );
    });

    test('maps values to cells row-major and treats 0 as empty', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 0],
        <int>[0, 4],
      ]);

      expect(board.at(0, 0)?.value, 2);
      expect(board.at(0, 1), isNull);
      expect(board.at(1, 1)?.value, 4);
      expect(board.emptyIndices, <int>[1, 2]);
    });
  });

  group('Board.hasMove', () {
    test('returns true while an empty cell remains', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 0],
      ]);

      expect(board.hasMove, isTrue);
    });

    test('returns true on a full board with two equal neighbours in a row', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 2, 4, 8],
        <int>[4, 8, 16, 32],
        <int>[2, 4, 8, 16],
        <int>[4, 8, 16, 32],
      ]);

      expect(board.hasMove, isTrue);
    });

    test('returns true on a full board with equal neighbours in a column', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 4, 8, 16],
        <int>[2, 8, 16, 32],
        <int>[4, 16, 32, 64],
        <int>[8, 32, 64, 128],
      ]);

      expect(board.hasMove, isTrue);
    });

    test('returns false when the board is full and no neighbours match', () {
      final Board board = Board.fromValues(<List<int>>[
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
        <int>[2, 4, 2, 4],
        <int>[4, 2, 4, 2],
      ]);

      expect(board.isFull, isTrue);
      expect(board.hasMove, isFalse);
    });
  });

  group('Board.withTileAt', () {
    test('returns a new board and leaves the original untouched', () {
      final Board board = Board.empty(2);

      final Board next = board.withTileAt(0, const Tile(id: 99, value: 2));

      expect(next.at(0, 0)?.value, 2);
      expect(board.at(0, 0), isNull);
    });
  });
}
