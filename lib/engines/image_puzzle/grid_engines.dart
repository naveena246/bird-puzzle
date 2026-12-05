import 'dart:math' as math;

/// Tile Swap: drag one tile onto another to exchange them.
class TileSwapEngine {
  TileSwapEngine({required this.cols, required this.rows, int seed = 1}) {
    arrangement = List<int>.generate(cols * rows, (i) => i);
    _shuffle(math.Random(seed));
  }
  final int cols, rows;
  late List<int> arrangement; // arrangement[position] = tile id
  int moves = 0;

  int get total => cols * rows;
  int get correct => [
    for (var i = 0; i < total; i++)
      if (arrangement[i] == i) 1,
  ].length;
  bool get isComplete => correct == total;

  void _shuffle(math.Random rnd) {
    var guard = 0;
    do {
      arrangement.shuffle(rnd);
      guard++;
    } while ((isComplete || correct > total ~/ 3) && guard < 100);
    if (isComplete) swap(0, total - 1, count: false);
  }

  /// Returns true if something changed.
  bool swap(int a, int b, {bool count = true}) {
    if (a == b) return false;
    final t = arrangement[a];
    arrangement[a] = arrangement[b];
    arrangement[b] = t;
    if (count) moves++;
    return true;
  }

  /// Hint: the position whose tile is wrong and the position it belongs to.
  (int from, int to)? hint() {
    for (var i = 0; i < total; i++) {
      if (arrangement[i] != i) return (arrangement.indexOf(i), i);
    }
    return null;
  }
}

/// Strip puzzle: reorder strips (vertical or horizontal) by moving one to a new slot.
class StripEngine {
  StripEngine({required this.count, required this.horizontal, int seed = 1}) {
    order = List<int>.generate(count, (i) => i);
    var guard = 0;
    do {
      order.shuffle(math.Random(seed + guard));
      guard++;
    } while ((isComplete || _fixed() > count ~/ 3) && guard < 100);
    if (isComplete) {
      final f = order.removeAt(0);
      order.add(f);
    }
  }

  final int count;

  /// true: strips are horizontal bands stacked vertically.
  final bool horizontal;
  late List<int> order; // order[slot] = strip id
  int moves = 0;

  int _fixed() => [
    for (var i = 0; i < count; i++)
      if (order[i] == i) 1,
  ].length;
  int get correct => _fixed();
  bool get isComplete => correct == count;

  /// Swap strips between slots (drag one strip onto another).
  bool swap(int a, int b) {
    if (a == b) return false;
    final t = order[a];
    order[a] = order[b];
    order[b] = t;
    moves++;
    return true;
  }

  (int from, int to)? hint() {
    for (var i = 0; i < count; i++) {
      if (order[i] != i) return (order.indexOf(i), i);
    }
    return null;
  }
}

/// Rotate & Arrange: tiles are shuffled in position AND orientation.
/// A tile is correct only when both position and rotation (0 quarter-turns) match.
class RotateEngine {
  RotateEngine({
    required this.cols,
    required this.rows,
    required List<int> rotationChoices,
    int seed = 1,
  }) {
    final rnd = math.Random(seed);
    arrangement = List<int>.generate(cols * rows, (i) => i);
    do {
      arrangement.shuffle(rnd);
      rotation = [
        for (var i = 0; i < cols * rows; i++)
          rotationChoices[rnd.nextInt(rotationChoices.length)],
      ];
    } while (isComplete);
    // Guarantee at least some tile needs turning (never position-only).
    if (rotation.every((r) => r == 0)) {
      rotation[0] = rotationChoices.firstWhere((r) => r != 0, orElse: () => 1);
    }
  }
  final int cols, rows;
  late List<int> arrangement; // arrangement[position] = tile id
  late List<int> rotation; // quarter turns clockwise, indexed by POSITION
  int moves = 0;

  int get total => cols * rows;
  bool tileCorrect(int pos) =>
      arrangement[pos] == pos && rotation[pos] % 4 == 0;
  int get correct => [
    for (var i = 0; i < total; i++)
      if (tileCorrect(i)) 1,
  ].length;
  bool get isComplete => correct == total;

  void rotate(int pos) {
    rotation[pos] = (rotation[pos] + 1) % 4;
    moves++;
  }

  bool swap(int a, int b) {
    if (a == b) return false;
    final t = arrangement[a];
    arrangement[a] = arrangement[b];
    arrangement[b] = t;
    final r = rotation[a];
    rotation[a] = rotation[b];
    rotation[b] = r;
    moves++;
    return true;
  }

  int? hintPosition() {
    for (var i = 0; i < total; i++) {
      if (!tileCorrect(i)) return i;
    }
    return null;
  }
}

/// Missing Pieces: a picture with holes; drag matching pieces (plus distractors) into them.
class MissingEngine {
  MissingEngine({
    required this.cols,
    required this.rows,
    required int missing,
    required int distractors,
    int seed = 1,
  }) {
    final rnd = math.Random(seed);
    final cells = List<int>.generate(cols * rows, (i) => i)..shuffle(rnd);
    holes = cells.take(missing).toList()..sort();
    // Distractors are ids >= total (taken from a different picture by the UI).
    final ids = <int>[
      ...holes,
      for (var i = 0; i < distractors; i++) cols * rows + i,
    ];
    tray = ids..shuffle(rnd);
  }
  final int cols, rows;
  late final List<int> holes; // cell indices that are missing
  late final List<int> tray; // piece ids; id >= cols*rows are distractors
  final Set<int> filled = {};
  int moves = 0;

  int get total => holes.length;
  bool get isComplete => filled.length == total;
  bool isDistractor(int id) => id >= cols * rows;
  List<int> get loose => [
    for (final id in tray)
      if (!filled.contains(id)) id,
  ];

  /// Try to drop piece [id] on [cell]; true if accepted.
  bool tryPlace(int id, int cell) {
    if (!holes.contains(cell) || filled.contains(cell)) return false;
    moves++;
    if (id == cell) {
      filled.add(cell);
      return true;
    }
    return false;
  }
}

/// Double Trouble: two boards, one shared tray of mixed pieces.
class DoubleEngine {
  DoubleEngine({required this.cols, required this.rows, int seed = 1}) {
    final n = cols * rows;
    // piece id = board * n + cell
    tray = List<int>.generate(2 * n, (i) => i)..shuffle(math.Random(seed));
  }
  final int cols, rows;
  late final List<int> tray;
  final Set<int> placed = {};
  int moves = 0;

  int get cellsPerBoard => cols * rows;
  int get total => cellsPerBoard * 2;
  bool get isComplete => placed.length == total;
  int boardOf(int id) => id ~/ cellsPerBoard;
  int cellOf(int id) => id % cellsPerBoard;
  List<int> get loose => [
    for (final id in tray)
      if (!placed.contains(id)) id,
  ];
  int placedOn(int board) => placed.where((id) => boardOf(id) == board).length;

  /// Drop piece [id] on board [board], cell [cell].
  bool tryPlace(int id, int board, int cell) {
    if (placed.contains(id)) return false;
    moves++;
    if (boardOf(id) == board && cellOf(id) == cell) {
      placed.add(id);
      return true;
    }
    return false;
  }
}
