import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:twenty_forty_eight/game/difficulty.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twenty_forty_eight/data/shared_preferences_best_score_store.dart';

/// Checks the best score reaches the platform's own store, on a real device.
///
/// What this can and cannot prove: `flutter test integration_test` installs
/// the app fresh for every run and uninstalls it afterwards, which wipes the
/// container, so a test here can never span two launches. It therefore checks
/// the strongest thing one launch allows — that the value survives a reload
/// straight from the platform, not merely the Dart-side cache.
///
/// Persistence across launches is verified by hand; CLAUDE.md records how.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  testWidgets('a saved score survives a reload from the platform store',
      (_) async {
    final SharedPreferencesBestScoreStore store =
        SharedPreferencesBestScoreStore();
    await store.save(4, Difficulty.classic, 1234);

    // Drops the Dart-side cache and re-reads through the platform channel.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    expect(await store.load(4, Difficulty.classic), 1234);
  });

  testWidgets('each board size keeps its own record', (_) async {
    final SharedPreferencesBestScoreStore store =
        SharedPreferencesBestScoreStore();

    await store.save(4, Difficulty.classic, 1234);
    await store.save(6, Difficulty.classic, 99);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    expect(await store.load(4, Difficulty.classic), 1234);
    expect(await store.load(6, Difficulty.classic), 99);
    // An unused size must answer 0 rather than leak another's score.
    expect(await store.load(5, Difficulty.classic), 0);
  });

  testWidgets('an absent record reads as zero, not as an error', (_) async {
    final SharedPreferencesBestScoreStore store =
        SharedPreferencesBestScoreStore();

    expect(await store.load(4, Difficulty.classic), 0);
  });
}
