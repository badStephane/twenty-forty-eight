/// Remembers whether the player wants sound, across sessions.
///
/// Separate from the best-score store: the two have nothing to do with each
/// other, and a single "settings" bag would grow into a junk drawer.
abstract class SoundPreferenceStore {
  Future<bool> load();

  Future<void> save({required bool isSoundOn});
}

/// A store that keeps its value for the lifetime of the process only.
class InMemorySoundPreferenceStore implements SoundPreferenceStore {
  InMemorySoundPreferenceStore({bool isSoundOn = true})
      : _isSoundOn = isSoundOn;

  bool _isSoundOn;

  @override
  Future<bool> load() async => _isSoundOn;

  @override
  Future<void> save({required bool isSoundOn}) async => _isSoundOn = isSoundOn;
}
