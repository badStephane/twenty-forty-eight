import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:twenty_forty_eight/data/audio_players_sound_player.dart';
import 'package:twenty_forty_eight/game/sound_effect.dart';

/// Exercises the real audio stack on a real device.
///
/// A widget test cannot do this: it has no audio session, so it can only
/// check that the engine *asked* for a sound. Everything that actually goes
/// wrong with audio — a missing asset, a clip the platform cannot decode, a
/// session the OS refuses — only shows up here.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loads every clip and plays it without error',
      (WidgetTester tester) async {
    final List<Object> failures = <Object>[];
    final AudioPlayersSoundPlayer player = AudioPlayersSoundPlayer(
      onError: (Object error, StackTrace stack) => failures.add(error),
    );

    // Proves the three assets were found and decoded by the platform.
    await player.ready;

    for (final SoundEffect effect in SoundEffect.values) {
      player.play(effect);
      await player.lastPlayback;
      expect(failures, isEmpty, reason: 'playing $effect failed: $failures');
    }

    await player.dispose();
  });

  testWidgets('replays a clip that is already running',
      (WidgetTester tester) async {
    final List<Object> failures = <Object>[];
    final AudioPlayersSoundPlayer player = AudioPlayersSoundPlayer(
      onError: (Object error, StackTrace stack) => failures.add(error),
    );
    await player.ready;

    // Swiping fast enough to retrigger a clip mid-playback is normal play,
    // and must restart it rather than be swallowed or throw.
    for (int i = 0; i < 5; i++) {
      player.play(SoundEffect.move);
      await player.lastPlayback;
    }

    expect(failures, isEmpty, reason: '$failures');
    await player.dispose();
  });

  testWidgets('playing after dispose is a no-op, not a crash',
      (WidgetTester tester) async {
    final List<Object> failures = <Object>[];
    final AudioPlayersSoundPlayer player = AudioPlayersSoundPlayer(
      onError: (Object error, StackTrace stack) => failures.add(error),
    );
    await player.ready;
    await player.dispose();

    player.play(SoundEffect.merge);
    await player.lastPlayback;

    expect(failures, isEmpty);
  });
}
