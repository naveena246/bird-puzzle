import 'dart:ui';

/// A draggable object. Objects with the same [group] are interchangeable.
class PlaceItem {
  const PlaceItem(this.id, this.group);
  final String id;
  final String group;
}

/// A place an object can be dropped. [area] is the region (in the board's
/// own normalised coordinates) in which a drop counts; [center] is where the
/// object comes to rest.
class PlaceSpot {
  const PlaceSpot(
    this.id,
    this.group,
    this.center,
    this.area, [
    this.alsoAreas = const [],
  ]);
  final String id;
  final String group;
  final Offset center;
  final Rect area;

  /// Further regions that count too, for something at home in two places
  /// (a crocodile in the water and on the bank).
  final List<Rect> alsoAreas;

  bool accepts(Offset p) =>
      area.contains(p) || alsoAreas.any((r) => r.contains(p));

  factory PlaceSpot.circle(
    String id,
    String group,
    Offset center,
    double radius,
  ) => PlaceSpot(
    id,
    group,
    center,
    Rect.fromCircle(center: center, radius: radius),
  );
}

/// Pure-Dart engine for "drop an object where it belongs" games (Build the
/// Animal, Wildlife Tangram, Build the Gir Forest).
class ObjectPlacementEngine {
  ObjectPlacementEngine({required this.items, required this.spots});
  final List<PlaceItem> items;
  final List<PlaceSpot> spots;

  /// item id → spot id.
  final Map<String, String> placed = {};
  int moves = 0;
  int mistakes = 0;

  int get total => items.length;
  int get progress => placed.length;
  bool get isComplete => placed.length == total;
  List<PlaceItem> get loose => [
    for (final i in items)
      if (!placed.containsKey(i.id)) i,
  ];
  PlaceSpot spotFor(String itemId) =>
      spots.firstWhere((s) => s.id == placed[itemId]);
  bool spotTaken(String spotId) => placed.containsValue(spotId);

  /// Tries to place [itemId] at [point]. Returns the spot used, or null when
  /// the drop was not on a free spot of the right group.
  PlaceSpot? tryPlace(String itemId, Offset point) {
    if (placed.containsKey(itemId)) return null;
    final item = items.firstWhere((i) => i.id == itemId);
    moves++;
    PlaceSpot? best;
    var bestD = double.infinity;
    for (final s in spots) {
      if (s.group != item.group || spotTaken(s.id) || !s.accepts(point)) {
        continue;
      }
      final d = (s.center - point).distanceSquared;
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    if (best == null) {
      mistakes++;
      return null;
    }
    placed[itemId] = best.id;
    return best;
  }
}
