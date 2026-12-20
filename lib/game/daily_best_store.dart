/// Persists the best score of each daily challenge, one record per day.
///
/// Kept apart from [BestScoreStore] on purpose: a daily run is a different
/// contest. Its board was dealt to everyone, so its score belongs next to
/// the other scores of that same day, not in the all-time record of free
/// play — where it would both inflate the record and be inflated by it.
///
/// Days are addressed by [DailyChallenge.key] rather than by a `DateTime`,
/// so the store never has to agree with anyone about time zones.
abstract class DailyBestStore {
  Future<int> load(String dayKey);

  Future<void> save(String dayKey, int score);
}

/// A store that keeps its values for the lifetime of the process only.
class InMemoryDailyBestStore implements DailyBestStore {
  final Map<String, int> _bests = <String, int>{};

  @override
  Future<int> load(String dayKey) async => _bests[dayKey] ?? 0;

  @override
  Future<void> save(String dayKey, int score) async => _bests[dayKey] = score;
}
