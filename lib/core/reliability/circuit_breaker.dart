/// Stops running something that keeps failing: after [limit] failures within
/// [window], it stays "open" (do not use) for [cooldown].
class CircuitBreaker {
  CircuitBreaker({
    this.limit = 3,
    this.window = const Duration(minutes: 5),
    this.cooldown = const Duration(minutes: 10),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final int limit;
  final Duration window, cooldown;
  final DateTime Function() _now;
  final _failures = <String, List<DateTime>>{};
  final _openUntil = <String, DateTime>{};

  /// Records a failure of [key]. True if that has just made it unusable.
  bool fail(String key) {
    final now = _now();
    final list = _failures.putIfAbsent(key, () => [])
      ..removeWhere((t) => now.difference(t) > window)
      ..add(now);
    if (list.length < limit) return false;
    list.clear();
    _openUntil[key] = now.add(cooldown);
    return true;
  }

  bool isOpen(String key) {
    final until = _openUntil[key];
    return until != null && _now().isBefore(until);
  }
}
