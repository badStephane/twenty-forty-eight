import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/data/audio_players_sound_player.dart';

/// The audio session is the one part of the sound stack no test on any
/// machine can hear, so what it asks the OS for is pinned here instead.
void main() {
  group('iOS audio session', () {
    test('uses playback, so the ring/silent switch cannot silence the game',
        () {
      // Ambient was the first choice, and it is why two devices reported
      // "no sound": iOS mutes an ambient session whenever the handset's
      // silent switch is on, and a player who flipped that switch for
      // notifications has no way to tell a muted game from a broken one.
      expect(
        AudioPlayersSoundPlayer.audioContext.iOS.category,
        AVAudioSessionCategory.playback,
      );
    });

    test('mixes with others, so it never stops the player\'s music', () {
      // Playback on its own takes the device's audio to itself. The game is
      // a few short bleeps; it has no business ending someone's podcast.
      expect(
        AudioPlayersSoundPlayer.audioContext.iOS.options,
        contains(AVAudioSessionOptions.mixWithOthers),
      );
    });
  });

  group('Android audio session', () {
    test('claims no audio focus, for the same reason', () {
      expect(
        AudioPlayersSoundPlayer.audioContext.android.audioFocus,
        AndroidAudioFocus.none,
      );
    });

    test('declares itself a game', () {
      expect(
        AudioPlayersSoundPlayer.audioContext.android.usageType,
        AndroidUsageType.game,
      );
    });
  });
}
