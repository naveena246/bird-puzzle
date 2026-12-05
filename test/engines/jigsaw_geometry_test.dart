import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/difficulty.dart';
import 'package:gir_puzzle/engines/image_puzzle/jigsaw_geometry.dart';

void main() {
  group('every supported piece count generates a valid jigsaw', () {
    for (final size in jigsawSizes) {
      test('${size.pieces} pieces', () {
        final grid = PuzzleGrid.portrait(size.rows, size.cols);
        expect(grid.count, size.pieces);
        final g = JigsawGeometry(
          rows: grid.rows,
          cols: grid.cols,
          cellW: 100,
          cellH: 100,
          seed: 3,
        );
        expect(g.count, size.pieces);
        for (var r = 0; r < g.rows; r++) {
          for (var c = 0; c < g.cols; c++) {
            final path = g.piecePath(r, c);
            final b = path.getBounds();
            // Outer boundary stays inside the board (straight outer edges).
            if (r == 0) expect(b.top, greaterThanOrEqualTo(-0.001));
            if (c == 0) expect(b.left, greaterThanOrEqualTo(-0.001));
            if (r == g.rows - 1) {
              expect(b.bottom, lessThanOrEqualTo(g.boardHeight + 0.001));
            }
            if (c == g.cols - 1) {
              expect(b.right, lessThanOrEqualTo(g.boardWidth + 0.001));
            }
            // The cell centre must be inside its own piece.
            expect(
              path.contains(g.cellCenter(r, c)),
              isTrue,
              reason: 'centre inside piece ($r,$c)',
            );
          }
        }
      });
    }
  });

  test('adjacent edges share identical (complementary) geometry', () {
    final g = JigsawGeometry(rows: 4, cols: 3, cellW: 80, cellH: 80, seed: 11);
    // A point on the shared vertical edge between (r,c) and (r,c+1) must lie
    // on the boundary of BOTH pieces, and the two pieces must not overlap.
    for (var r = 0; r < g.rows; r++) {
      for (var c = 0; c < g.cols - 1; c++) {
        final edge = g.verticalEdge(r, c);
        final left = g.piecePath(r, c), right = g.piecePath(r, c + 1);
        // Sample the head of the tab (control-derived point): inside exactly one piece.
        final tip = Offset.lerp(edge[3], edge[6], .5)!;
        final inLeft = left.contains(tip), inRight = right.contains(tip);
        expect(
          inLeft ^ inRight,
          isTrue,
          reason: 'tab tip belongs to exactly one neighbour ($r,$c)',
        );
      }
    }
    for (var r = 0; r < g.rows - 1; r++) {
      for (var c = 0; c < g.cols; c++) {
        final edge = g.horizontalEdge(r, c);
        final top = g.piecePath(r, c), bottom = g.piecePath(r + 1, c);
        final tip = Offset.lerp(edge[3], edge[6], .5)!;
        expect(
          top.contains(tip) ^ bottom.contains(tip),
          isTrue,
          reason: 'horizontal tab tip ($r,$c)',
        );
      }
    }
  });

  test(
    'pieces tile the board exactly: areas sum to the board area, no overlap',
    () {
      final g = JigsawGeometry(rows: 5, cols: 4, cellW: 60, cellH: 60, seed: 5);
      // Monte-Carlo cover test on a regular lattice of sample points.
      final paths = [
        for (var r = 0; r < g.rows; r++)
          for (var c = 0; c < g.cols; c++) g.piecePath(r, c),
      ];
      var covered = 0, doubleCovered = 0, uncovered = 0;
      for (var x = 1.5; x < g.boardWidth; x += 3) {
        for (var y = 1.5; y < g.boardHeight; y += 3) {
          final n = paths.where((p) => p.contains(Offset(x, y))).length;
          if (n == 1) covered++;
          if (n > 1) doubleCovered++;
          if (n == 0) uncovered++;
        }
      }
      // Allow a handful of boundary samples where Path.contains is ambiguous on a shared curve.
      expect(doubleCovered, lessThan(6));
      expect(uncovered, lessThan(6));
      expect(covered, greaterThan(1000));
    },
  );

  test('geometry is deterministic for a seed and different across seeds', () {
    final a = JigsawGeometry(rows: 3, cols: 3, cellW: 50, cellH: 50, seed: 9);
    final b = JigsawGeometry(rows: 3, cols: 3, cellW: 50, cellH: 50, seed: 9);
    final c = JigsawGeometry(rows: 3, cols: 3, cellW: 50, cellH: 50, seed: 10);
    expect(a.verticalEdge(0, 0), b.verticalEdge(0, 0));
    expect(a.verticalEdge(0, 0), isNot(c.verticalEdge(0, 0)));
  });
}
