/// Centralised difficulty system. Nothing in the UI hardcodes these rules;
/// each game asks [DifficultyRules] for what it needs.
enum Difficulty { beginner, easy, medium, advanced, expert }

class JigsawSize {
  const JigsawSize(this.pieces, this.rows, this.cols);
  final int pieces;
  final int rows; // as listed in the brief (landscape rows x columns)
  final int cols;
}

/// All supported jigsaw sizes (brief table). Rows/cols are the brief's
/// landscape values; portrait boards transpose them (see [PuzzleGrid]).
const jigsawSizes = <JigsawSize>[
  JigsawSize(4, 2, 2),
  JigsawSize(6, 2, 3),
  JigsawSize(9, 3, 3),
  JigsawSize(12, 3, 4),
  JigsawSize(16, 4, 4),
  JigsawSize(20, 4, 5),
  JigsawSize(25, 5, 5),
  JigsawSize(30, 5, 6),
  JigsawSize(36, 6, 6),
  JigsawSize(40, 5, 8),
  JigsawSize(48, 6, 8),
];

JigsawSize jigsawSizeFor(int pieces) =>
    jigsawSizes.firstWhere((s) => s.pieces == pieces);

class DifficultyRules {
  const DifficultyRules._();

  /// Primary presets (brief): Beginner 6, Easy 9, Medium 16, Advanced 25, Expert 40.
  static int jigsawPieces(Difficulty d) => switch (d) {
    Difficulty.beginner => 6,
    Difficulty.easy => 9,
    Difficulty.medium => 16,
    Difficulty.advanced => 25,
    Difficulty.expert => 40,
  };

  /// Time allowed to finish one game: 1:30 on Beginner, Easy and Medium; a
  /// little longer on Advanced and Expert. The jigsaw grows with its piece
  /// count instead, since 40 pieces cannot be done in the time 9 can.
  static Duration timeLimit(Difficulty d, {int? jigsawPieces}) {
    if (jigsawPieces != null) {
      const free = 16; // up to here, the standard 1:30
      final extra = jigsawPieces > free ? (jigsawPieces - free) * 8 : 0;
      return Duration(seconds: 90 + extra);
    }
    return Duration(
      seconds: switch (d) {
        Difficulty.beginner || Difficulty.easy || Difficulty.medium => 90,
        Difficulty.advanced => 120,
        Difficulty.expert => 150,
      },
    );
  }

  /// Magnetic snap radius as a fraction of the smaller cell side.
  static double snapTolerance(Difficulty d) => switch (d) {
    Difficulty.beginner => 0.95,
    Difficulty.easy => 0.8,
    Difficulty.medium => 0.65,
    Difficulty.advanced => 0.5,
    Difficulty.expert => 0.42,
  };

  /// Tile swap / rotate grids (cols x rows in portrait).
  static (int cols, int rows) tileGrid(Difficulty d) => switch (d) {
    Difficulty.beginner => (2, 3),
    Difficulty.easy => (3, 3),
    Difficulty.medium => (3, 4),
    Difficulty.advanced => (4, 5),
    Difficulty.expert => (5, 6),
  };

  static (int cols, int rows) rotateGrid(Difficulty d) => switch (d) {
    Difficulty.beginner => (2, 2),
    Difficulty.easy => (2, 3),
    Difficulty.medium => (3, 3),
    Difficulty.advanced => (3, 4),
    Difficulty.expert => (4, 5),
  };

  static int stripCount(Difficulty d) => switch (d) {
    Difficulty.beginner => 4,
    Difficulty.easy => 5,
    Difficulty.medium => 6,
    Difficulty.advanced => 8,
    Difficulty.expert => 10,
  };

  /// Rotation complexity: quarter-turn choices a tile may start with.
  static List<int> rotationChoices(Difficulty d) => switch (d) {
    Difficulty.beginner => [0, 2],
    Difficulty.easy => [0, 1, 3],
    _ => [0, 1, 2, 3],
  };

  /// Missing pieces: (grid cols, grid rows, missing count, distractors).
  static ({int cols, int rows, int missing, int distractors}) missing(
    Difficulty d,
  ) => switch (d) {
    Difficulty.beginner => (cols: 3, rows: 4, missing: 3, distractors: 0),
    Difficulty.easy => (cols: 3, rows: 4, missing: 4, distractors: 1),
    Difficulty.medium => (cols: 4, rows: 5, missing: 5, distractors: 2),
    Difficulty.advanced => (cols: 4, rows: 5, missing: 7, distractors: 3),
    Difficulty.expert => (cols: 5, rows: 6, missing: 9, distractors: 4),
  };

  /// Double Trouble: (cols, rows) of EACH of the two boards.
  static (int cols, int rows) doubleGrid(Difficulty d) => switch (d) {
    Difficulty.beginner => (2, 2),
    Difficulty.easy => (2, 3),
    Difficulty.medium => (3, 3),
    Difficulty.advanced => (3, 4),
    Difficulty.expert => (4, 4),
  };

  /// Number of items in matching rounds.
  static int matchItems(Difficulty d) => switch (d) {
    Difficulty.beginner => 3,
    Difficulty.easy => 4,
    Difficulty.medium => 5,
    Difficulty.advanced => 6,
    Difficulty.expert => 7,
  };

  static int matchDistractors(Difficulty d) => switch (d) {
    Difficulty.beginner || Difficulty.easy => 0,
    Difficulty.medium => 1,
    _ => 2,
  };

  /// How many tangram pieces start pre-solved (guide strength).
  static int tangramGhostLevel(Difficulty d) => switch (d) {
    Difficulty.beginner => 2, // coloured guide per piece
    Difficulty.easy => 1, // outline guide
    _ => 0, // silhouette only
  };

  /// Forest builder object count.
  static int forestObjects(Difficulty d) => switch (d) {
    Difficulty.beginner => 4,
    Difficulty.easy => 5,
    Difficulty.medium => 7,
    Difficulty.advanced => 9,
    Difficulty.expert => 10,
  };

  /// null = unlimited peeks.
  static int? hintsAllowed(Difficulty d) => d == Difficulty.expert ? 3 : null;

  /// Whether the reference/ghost image is shown faintly on the board.
  static bool ghostPreview(Difficulty d) =>
      d == Difficulty.beginner || d == Difficulty.easy;
}
