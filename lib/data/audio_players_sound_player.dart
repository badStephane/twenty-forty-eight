import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../game/sound_effect.dart';
import '../game/sound_player.dart';

/// Told about a playback failure. Replaced in tests; logs by default.
typedef AudioFailureHandler = void Function(Object error, StackTrace stack);

/// Plays the game's effects through `audioplayers`.
///
/// One player per effect, each holding its clip already loaded. Sharing a
/// single player would cut a merge chime short the moment the next swipe
/// landed, and loading on demand would make the first of each sound arrive
/// late, after the tile it belongs to had already stopped moving.
class AudioPlayersSoundPlayer implements SoundPlayer {
  AudioPlayersSoundPlayer({AudioFailureHandler? onError})
      : _onError = onError ?? _logFailure {
    _ready = _prepare();
  }

  static void _logFailure(Object error, StackTrace stackTrace) {
    debugPrint('Sound failed: $error\n$stackTrace');
  }

  static const Map<SoundEffect, String> _assets = <SoundEffect, String>{
    SoundEffect.move: 'audio/move.wav',
    SoundEffect.merge: 'audio/merge.wav',
    SoundEffect.milestone: 'audio/milestone.wav',
    SoundEffect.gameOver: 'audio/game_over.wav',
  };

  final Map<SoundEffect, AudioPlayer> _players = <SoundEffect, AudioPlayer>{};
  final AudioFailureHandler _onError;

  late final Future<void> _ready;
  bool _isDisposed = false;

  /// What the game asks the OS for before it plays anything.
  ///
  /// Exposed so a test can pin it: the audio session is the one part of the
  /// sound stack that no test, on any machine, can actually hear.
  ///
  /// `playback` rather than `ambient` because an ambient session is silenced
  /// by the iPhone's ring/silent switch, and a player who keeps that switch
  /// on cannot tell a muted game from a broken one. `mixWithOthers` keeps
  /// the politeness that ambient gave for free: a handful of short bleeps
  /// should play over someone's music, never end it.
  static final AudioContext audioContext = AudioContext(
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const <AVAudioSessionOptions>{
        AVAudioSessionOptions.mixWithOthers,
      },
    ),
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  /// Completes once the audio session is set up and all three clips are
  /// loaded. Await it to prove on a real device that the assets decode.
  Future<void> get ready => _ready;

  /// How far into its clip [effect] has got, or null when it has never
  /// played.
  ///
  /// Exposed for the integration test. A player can accept a clip, report
  /// no error and still never leave the starting line; only a position that
  /// moves proves the device is really working through the audio.
  Future<Duration?> positionOf(SoundEffect effect) async =>
      _players[effect]?.getCurrentPosition();

  /// The playback started by the last [play], so a test need not sleep.
  Future<void>? lastPlayback;

  Future<void> _prepare() async {
    await AudioPlayer.global.setAudioContext(audioContext);

    for (final MapEntry<SoundEffect, String> entry in _assets.entries) {
      final AudioPlayer player = AudioPlayer(playerId: entry.key.name);
      // Low latency keeps the clip decoded and ready, so the sound does not
      // trail the swipe. It is an Android-only setting in practice: the
      // darwin plugin treats `setPlayerMode` as a no-op, which is also why
      // it cannot be the reason an iPhone stays quiet.
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(entry.value));
      _players[entry.key] = player;
    }
  }

  @override
  void play(SoundEffect effect) {
    if (_isDisposed) return;
    // Deliberately not awaited: a sound effect must never hold up a move.
    final Future<void> playback = _playWhenReady(effect);
    lastPlayback = playback;
    unawaited(playback);
  }

  Future<void> _playWhenReady(SoundEffect effect) async {
    try {
      await _ready;
      if (_isDisposed) return;
      final AudioPlayer? player = _players[effect];
      if (player == null) return;
      // Rewind first: a second swipe during a clip should restart it rather
      // than be swallowed because the player is already at the end.
      await player.seek(Duration.zero);
      await player.resume();
    } catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    for (final AudioPlayer player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
