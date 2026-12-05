import 'dart:math' as math;

/// Pure-Dart engine for every "drag A onto B" game (Match the Shadow, Track
/// the Footprints, Find My Home, Feeding Time, Know My Name).
///
/// A draggable can be accepted by one or many targets ([accepts]); a target
/// can hold many draggables. Items listed in [required] must be placed to
/// finish; the rest are distractors that may stay in the tray.
class MatchingEngine {
  MatchingEngine({
    required List<String> draggables,
    required this.targets,
    required this.accepts,
    Set<String>? required,
    int seed = 1,
  }) : draggables = List.of(draggables)..shuffle(math.Random(seed)),
       required = required ?? draggables.toSet();

  /// Tray order (shuffled once, stable).
  final List<String> draggables;
  final List<String> targets;
  final bool Function(String draggable, String target) accepts;
  final Set<String> required;

  /// draggable id → target id, for items already placed correctly.
  final Map<String, String> placement = {};
  int moves = 0;
  int mistakes = 0;

  List<String> get loose => [
    for (final d in draggables)
      if (!placement.containsKey(d)) d,
  ];
  List<String> placedOn(String target) => [
    for (final e in placement.entries)
      if (e.value == target) e.key,
  ];
  int get progress => required.where(placement.containsKey).length;
  int get total => required.length;
  bool get isComplete => progress == total;

  /// Attempt to drop [draggable] on [target]. Returns true when accepted.
  bool tryPlace(String draggable, String target) {
    if (placement.containsKey(draggable) || !targets.contains(target)) {
      return false;
    }
    moves++;
    if (accepts(draggable, target)) {
      placement[draggable] = target;
      return true;
    }
    mistakes++;
    return false;
  }
}
