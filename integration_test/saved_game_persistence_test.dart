import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twenty_forty_eight/data/shared_preferences_saved_game_store.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:twenty_forty_eight/game/saved_game.dart';
import 'package:twenty_forty_eight/game/tile.dart';

/// Checks the game in progress reaches the platform's own store.
///
/// Same limit as the best-score test: `flutter test integration_test`
/// installs fresh and uninstalls afterwards, so no test here spans two
/// launches. This checks the strongest thing one launch allows — a reload
/// straight from the platform rather than the Dart-side cache.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const String key = 'saved_game';

  setUp(() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  Board boardWithTiles() => Board.empty(5)
      .withTileAt(0, const Tile(id: 7, value: 64))
      .withTileAt(13, const Tile(id: 9, value: 8));

  testWidgets('a game survives a reload from the platform store', (_) async {
    final SharedPreferencesSavedGameStore store =
        SharedPreferencesSavedGameStore();
    await store.save(SavedGame(
      board: boardWithTiles(),
      score: 880,
      difficulty: Difficulty.hard,
      hasWon: true,
    ));

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final SavedGame? restored = await store.load();
    expect(restored, isNotNull);
    expect(restored!.score, 880);
    expect(restored.difficulty, Difficulty.hard);
    expect(restored.hasWon, isTrue);
    expect(restored.board.size, 5);
    expect(restored.board.toValues(), boardWithTiles().toValues());
    // The ids matter: the board view animates by them.
    expect(restored.board.atIndex(0)!.id, 7);
    expect(restored.board.atIndex(13)!.id, 9);
  });

  testWidgets('no saved game reads as none, not as an error', (_) async {
    expect(await SharedPreferencesSavedGameStore().load(), isNull);
  });

  testWidgets('unreadable bytes are discarded instead of failing forever',
      (_) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, 'this is not json');

    expect(await SharedPreferencesSavedGameStore().load(), isNull);

    // Dropped, so the next launch does not trip over the same bytes.
    await prefs.reload();
    expect(prefs.getString(key), isNull);
  });

  testWidgets('a save from a future version is refused', (_) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, '{"version":99,"size":4,"score":0}');

    expect(await SharedPreferencesSavedGameStore().load(), isNull);
  });

  testWidgets('clear really removes it', (_) async {
    final SharedPreferencesSavedGameStore store =
        SharedPreferencesSavedGameStore();
    await store.save(SavedGame(board: boardWithTiles(), score: 1));

    await store.clear();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getString(key), isNull);
  });
}
