import 'dart:math' as math;
import 'dart:ui';

/// Procedural interlocking jigsaw geometry.
///
/// Every interior edge is generated ONCE (10 control points of three cubic
/// Beziers, tab pointing to one side) and then used by BOTH neighbours: the
/// piece on one side walks it forward, the piece on the other side walks the
/// same points in reverse. Adjacent edges therefore share identical geometry
/// and always fit. Outer borders stay perfectly straight.
class JigsawGeometry {
  JigsawGeometry({
    required this.rows,
    required this.cols,
    required this.cellW,
    required this.cellH,
    int seed = 1,
  }) {
    final rnd = math.Random(seed);
    // vertical[r][c] = edge between (r,c) and (r,c+1); horizontal[r][c] = between (r,c) and (r+1,c)
    _vertical = List.generate(
      rows,
      (r) => List.generate(
        cols - 1,
        (c) => _edge(rnd, vertical: true, r: r, c: c),
      ),
    );
    _horizontal = List.generate(
      rows - 1,
      (r) =>
          List.generate(cols, (c) => _edge(rnd, vertical: false, r: r, c: c)),
    );
  }

  final int rows, cols;
  final double cellW, cellH;
  late final List<List<List<Offset>>> _vertical;
  late final List<List<List<Offset>>> _horizontal;

  double get boardWidth => cols * cellW;
  double get boardHeight => rows * cellH;
  int get count => rows * cols;

  /// Tab size relative to the edge length (a visible but not excessive knob).
  static const double _t = 0.1; // knob depth ≈ 2.5·t ≈ 25% of edge length

  List<Offset> _edge(
    math.Random rnd, {
    required bool vertical,
    required int r,
    required int c,
  }) {
    final sign = rnd.nextBool() ? 1.0 : -1.0;
    double j() => (rnd.nextDouble() - .5) * 0.04;
    final a = j(), b = j(), cc = j(), d = j(), e = j();
    // Normalised edge: t along 0..1, n perpendicular (tab outwards when positive).
    final pts = <(double, double)>[
      (0, 0),
      (0.2, a),
      (0.5 + b + d, -_t + cc),
      (0.5 - _t + b, _t + cc),
      (0.5 - 2 * _t + b - d, 3 * _t + cc),
      (0.5 + 2 * _t + b - d, 3 * _t + cc),
      (0.5 + _t + b, _t + cc),
      (0.5 + b + d, -_t + cc),
      (0.8, e),
      (1, 0),
    ];
    final len = vertical ? cellH : cellW;
    final x0 = vertical ? (c + 1) * cellW : c * cellW;
    final y0 = vertical ? r * cellH : (r + 1) * cellH;
    return [
      for (final (t, n) in pts)
        vertical
            ? Offset(x0 + n * len * sign, y0 + t * len)
            : Offset(x0 + t * len, y0 + n * len * sign),
    ];
  }

  void _forward(Path path, List<Offset> p) {
    path.cubicTo(p[1].dx, p[1].dy, p[2].dx, p[2].dy, p[3].dx, p[3].dy);
    path.cubicTo(p[4].dx, p[4].dy, p[5].dx, p[5].dy, p[6].dx, p[6].dy);
    path.cubicTo(p[7].dx, p[7].dy, p[8].dx, p[8].dy, p[9].dx, p[9].dy);
  }

  void _reverse(Path path, List<Offset> p) {
    path.cubicTo(p[8].dx, p[8].dy, p[7].dx, p[7].dy, p[6].dx, p[6].dy);
    path.cubicTo(p[5].dx, p[5].dy, p[4].dx, p[4].dy, p[3].dx, p[3].dy);
    path.cubicTo(p[2].dx, p[2].dy, p[1].dx, p[1].dy, p[0].dx, p[0].dy);
  }

  /// Raw 10-point edge geometry shared by two neighbours (exposed for tests).
  List<Offset> verticalEdge(int r, int c) => _vertical[r][c];
  List<Offset> horizontalEdge(int r, int c) => _horizontal[r][c];

  /// Piece outline in board coordinates (clockwise from top-left).
  Path piecePath(int r, int c) {
    final x0 = c * cellW, y0 = r * cellH, x1 = x0 + cellW, y1 = y0 + cellH;
    final path = Path()..moveTo(x0, y0);
    // top: left -> right
    r == 0 ? path.lineTo(x1, y0) : _forward(path, _horizontal[r - 1][c]);
    // right: top -> bottom
    c == cols - 1 ? path.lineTo(x1, y1) : _forward(path, _vertical[r][c]);
    // bottom: right -> left (reverse of the edge below)
    r == rows - 1 ? path.lineTo(x0, y1) : _reverse(path, _horizontal[r][c]);
    // left: bottom -> top (reverse of the edge to the left)
    c == 0 ? path.lineTo(x0, y0) : _reverse(path, _vertical[r][c - 1]);
    return path..close();
  }

  Offset cellCenter(int r, int c) => Offset((c + .5) * cellW, (r + .5) * cellH);
  Rect cellRect(int r, int c) =>
      Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH);
}

/// Grid orientation helper: the brief lists sizes as landscape rows x cols
/// (e.g. 40 = 5x8). Kiosk boards are portrait, so rows/cols are transposed.
class PuzzleGrid {
  const PuzzleGrid(this.rows, this.cols);
  final int rows, cols;
  int get count => rows * cols;

  factory PuzzleGrid.portrait(int briefRows, int briefCols) => PuzzleGrid(
    math.max(briefRows, briefCols),
    math.min(briefRows, briefCols),
  );
}
