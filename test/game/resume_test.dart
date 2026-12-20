import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/best_score_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/direction.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/game_state.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/saved_game_store.dart';
import 'package:twenty_forty_eight/game/tile.dart';
import 'package:twenty_forty_eight/game/tile_spawner.dart';

const List<int> emptyRow = <int>[0, 0, 0, 0];

GameController buildController({
  SavedGameStore? savedGames,
  BestScoreStore? bestScores,
  Board? initialBoard,
  int boardSize = 4,
}) {
  return GameController(
    spawner: TileSpawner(random: Random(1)),
    bestScoreStore: bestScores ?? InMemoryBestScoreStore(),
    savedGameStore: savedGames ?? InMemorySavedGameStore(),
    boardSize: boardSize,
    initialBoard: initialBoard,
  );
}

Board twoTileBoard() => Board.fromValues(<List<int>>[
      <int>[2, 0, 0, 4],
      emptyRow,
      emptyRow,
      emptyRow,
    ]);

void main() {
  group('SavedGame', () {
    test('survives a round trip through a plain map', () {
      final SavedGame original = SavedGame(
        board: twoTileBoard(),
        score: 120,
        difficulty: Difficulty.hard,
        hasWon: true,
      );

      final SavedGame? restored = SavedGame.fromMap(original.toMap());

      expect(restored, isNotNull);
      expect(restored!.score, 120);
      expect(restored.difficulty, Difficulty.hard);
      expect(restored.hasWon, isTrue);
      expect(restored.board.toValues(), original.board.toValues());
    });

    test('keeps tile ids, which the animation depends on', () {
      final Board board = twoTileBoard();
      final List<int> ids = <int>[
        for (final Tile? tile in board.cells)
          if (tile != null) tile.id,
      ];

      final SavedGame restored =
          SavedGame.fromMap(SavedGame(board: board, score: 0).toMap())!;

      expect(
        <int>[
          for (final Tile? tile in restored.board.cells)
            if (tile != null) tile.id,
        ],
        ids,
      );
    });

    group('rejects rather than crashes on', () {
      test('a map missing its board', () {
        expect(SavedGame.fromMap(<String, Object?>{'score': 10}), isNull);
      });

      test('a cell count that is not square', () {
        final Map<String, Object?> map = SavedGame(
          board: twoTileBoard(),
          score: 0,
        ).toMap();
        (map['cells']! as List<Object?>).removeLast();

        expect(SavedGame.fromMap(map), isNull);
      });

      test('a negative score', () {
        final Map<String, Object?> map =
            SavedGame(board: twoTileBoard(), score: 0).toMap();
        map['score'] = -5;

        expect(SavedGame.fromMap(map), isNull);
      });

      test('a tile value that is not a power of two', () {
        final Map<String, Object?> map =
            SavedGame(board: twoTileBoard(), score: 0).toMap();
        (map['cells']! as List<Object?>)[0] = <String, Object?>{
          'id': 0,
          'value': 3,
        };

        expect(SavedGame.fromMap(map), isNull);
      });

      test('an unknown difficulty', () {
        final Map<String, Object?> map =
            SavedGame(board: twoTileBoard(), score: 0).toMap();
        map['difficulty'] = 'impossible';

        expect(SavedGame.fromMap(map), isNull);
      });

      test('complete nonsense', () {
        expect(SavedGame.fromMap(<String, Object?>{}), isNull);
      });
    });
  });

  group('Saving', () {
    test('writes the game out after a move', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      final GameController controller =
          buildController(savedGames: store, initialBoard: twoTileBoard());

      controller.move(Direction.left);
      await Future<void>.delayed(Duration.zero);

      final SavedGame? saved = await store.load();
      expect(saved, isNotNull);
      expect(saved!.score, controller.state.score);
      expect(saved.board.toValues(), controller.state.board.toValues());
    });

    test('writes nothing for a swipe that changed nothing', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      final GameController controller = buildController(
        savedGames: store,
        initialBoard: Board.fromValues(<List<int>>[
          <int>[0, 0, 0, 2],
          <int>[0, 0, 0, 4],
          <int>[0, 0, 0, 2],
          <int>[0, 0, 0, 4],
        ]),
      );

      controller.move(Direction.right);
      await Future<void>.delayed(Duration.zero);

      expect(await store.load(), isNull);
    });

    test('replaces the saved game on restart', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      final GameController controller =
          buildController(savedGames: store, initialBoard: twoTileBoard());
      controller.move(Direction.left);
      await Future<void>.delayed(Duration.zero);

      controller.restart();
      await Future<void>.delayed(Duration.zero);

      expect((await store.load())!.score, 0);
    });
  });

  group('Resuming', () {
    test('picks the game back up where it was left', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      await store.save(SavedGame(
        board: twoTileBoard(),
        score: 340,
        difficulty: Difficulty.hard,
      ));

      final GameController controller = buildController(savedGames: store);
      await controller.start();

      expect(controller.state.score, 340);
      expect(controller.difficulty, Difficulty.hard);
      expect(controller.state.board.toValues(), twoTileBoard().toValues());
    });

    test('restores the board size the game was played on', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      await store.save(SavedGame(
          board: Board.empty(6).withTileAt(
            0,
            const Tile(id: 0, value: 2),
          ),
          score: 0));

      final GameController controller = buildController(savedGames: store);
      await controller.start();

      expect(controller.boardSize, 6);
      expect(controller.state.board.size, 6);
    });

    test('deals a new game when nothing was saved', () async {
      final GameController controller = buildController();

      await controller.start();

      expect(controller.state.score, 0);
      expect(controller.state.board.toValues().expand((List<int> r) => r),
          isNot(everyElement(0)));
    });

    test('ignores a corrupt save rather than refusing to start', () async {
      final GameController controller =
          buildController(savedGames: _BrokenSavedGameStore());

      await controller.start();

      expect(controller.state.status, GameStatus.playing);
    });

    test('keeps spawning unique ids after a resume', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      await store.save(SavedGame(board: twoTileBoard(), score: 0));
      final GameController controller = buildController(savedGames: store);
      await controller.start();

      controller.move(Direction.left);

      final List<int> ids = <int>[
        for (final Tile? tile in controller.state.board.cells)
          if (tile != null) tile.id,
      ];
      expect(ids.toSet(), hasLength(ids.length), reason: 'ids: $ids');
    });

    test('remembers that the game had already been won', () async {
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      await store.save(
        SavedGame(board: twoTileBoard(), score: 0, hasWon: true),
      );

      final GameController controller = buildController(savedGames: store);
      await controller.start();

      // Resumed mid-game, not re-announced: the win already happened.
      expect(controller.state.hasWon, isTrue);
      expect(controller.state.status, GameStatus.playing);
    });

    test('loads the best score for the resumed size and level', () async {
      final BestScoreStore bestScores = InMemoryBestScoreStore();
      await bestScores.save(4, Difficulty.hard, 5000);
      final InMemorySavedGameStore store = InMemorySavedGameStore();
      await store.save(SavedGame(
        board: twoTileBoard(),
        score: 10,
        difficulty: Difficulty.hard,
      ));

      final GameController controller =
          buildController(savedGames: store, bestScores: bestScores);
      await controller.start();

      expect(controller.state.bestScore, 5000);
    });
  });
}

/// A store whose reads always fail.
class _BrokenSavedGameStore implements SavedGameStore {
  @override
  Future<SavedGame?> load() async => throw Exception('unreadable');

  @override
  Future<void> save(SavedGame game) async {}

  @override
  Future<void> clear() async {}
}
