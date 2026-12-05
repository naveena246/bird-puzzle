import 'dart:math' as math;
import 'dart:ui';

import 'jigsaw_geometry.dart';

enum PlaceOutcome { correct, wrong, outside }

/// Pure jigsaw game state (no Flutter widgets): shuffled tray, placed pieces,
/// snapping and completion detection. Unit-tested separately from rendering.
class JigsawEngine {
  JigsawEngine({
    required this.geometry,
    required this.snapTolerance,
    int seed = 1,
  }) {
    tray = List<int>.generate(geometry.count, (i) => i);
    shuffleNotSolved(tray, math.Random(seed));
  }

  final JigsawGeometry geometry;

  /// Snap radius as a fraction of the smaller cell side.
  final double snapTolerance;
  late final List<int> tray; // loose piece ids in tray order
  final Set<int> placed = {};
  int moves = 0;

  int get total => geometry.count;
  bool get isComplete => placed.length == total;
  List<int> get loose => [
    for (final id in tray)
      if (!placed.contains(id)) id,
  ];

  int rowOf(int id) => id ~/ geometry.cols;
  int colOf(int id) => id % geometry.cols;
  Offset correctCenter(int id) => geometry.cellCenter(rowOf(id), colOf(id));

  /// [boardPoint] is where the piece's cell-centre was released, in board units.
  PlaceOutcome tryPlace(int id, Offset boardPoint) {
    if (placed.contains(id)) return PlaceOutcome.wrong;
    final board = Rect.fromLTWH(
      0,
      0,
      geometry.boardWidth,
      geometry.boardHeight,
    ).inflate(math.min(geometry.cellW, geometry.cellH) * .25);
    if (!board.contains(boardPoint)) return PlaceOutcome.outside;
    moves++;
    final tol = snapTolerance * math.min(geometry.cellW, geometry.cellH);
    if ((boardPoint - correctCenter(id)).distance <= tol) {
      placed.add(id);
      return PlaceOutcome.correct;
    }
    return PlaceOutcome.wrong;
  }

  /// A good hint target: first loose piece in tray order.
  int? hintPiece() => loose.isEmpty ? null : loose.first;
}

/// Shuffle that guarantees the result differs from the identity order
/// (and, for n>2, is not trivially sorted).
void shuffleNotSolved<T extends Comparable<Object>>(
  List<T> list,
  math.Random rnd,
) {
  if (list.length < 2) return;
  final original = List<T>.of(list);
  var guard = 0;
  do {
    list.shuffle(rnd);
    guard++;
  } while (_sameOrder(original, list) && guard < 50);
  if (_sameOrder(original, list)) {
    final first = list.removeAt(0);
    list.add(first);
  }
}

bool _sameOrder<T>(List<T> a, List<T> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
