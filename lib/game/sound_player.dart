import 'sound_effect.dart';

/// Plays the game's sound effects.
///
/// An interface, so the engine never depends on an audio package and tests
/// can assert on what *would* have been played.
///
/// [play] is deliberately synchronous and returns nothing: a sound effect is
/// fire-and-forget, and the game must never wait on one.
abstract class SoundPlayer {
  void play(SoundEffect effect);

  Future<void> dispose();
}

/// A player that makes no sound. Used in tests and wherever audio is absent.
class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  void play(SoundEffect effect) {}

  @override
  Future<void> dispose() async {}
}
