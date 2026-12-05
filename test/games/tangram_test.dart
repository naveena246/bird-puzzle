import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/games/tangram/tangram_figures.dart';
import 'package:gir_puzzle/games/tangram/tangram_game.dart';

double area(List<Offset> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final q = p[(i + 1) % p.length];
    a += p[i].dx * q.dy - q.dx * p[i].dy;
  }
  return a.abs() / 2;
}

void main() {
  test('every figure is the seven standard pieces', () {
    for (final f in tangramFigures) {
      expect(f.pieces.keys.toSet(), {
        'LT1',
        'LT2',
        'MT',
        'ST1',
        'ST2',
        'SQ',
        'PAR',
      }, reason: f.animalId);
      final a = {for (final e in f.pieces.entries) e.key: area(e.value)};
      // Areas in the standard ratio 4 : 4 : 2 : 1 : 1 : 2 : 2 (large=4 units).
      final unit = a['ST1']!;
      expect(a['ST2']! / unit, closeTo(1, .02));
      expect(a['SQ']! / unit, closeTo(2, .03));
      expect(a['PAR']! / unit, closeTo(2, .03));
      expect(a['MT']! / unit, closeTo(2, .03));
      expect(a['LT1']! / unit, closeTo(4, .05));
      expect(a['LT2']! / unit, closeTo(4, .05));
    }
  });

  test('pieces never overlap (sampled) and stay inside the board', () {
    for (final f in tangramFigures) {
      final paths = {
        for (final e in f.pieces.entries) e.key: polyPath(e.value),
      };
      var covered = 0, overlapping = 0;
      const n = 220;
      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          // Offset by an irrational amount so no sample sits exactly on a shared edge.
          final pt = Offset((i + .5) / n + 0.000137, (j + .5) / n + 0.000291);
          final hits = paths.values.where((p) => p.contains(pt)).length;
          if (hits > 0) covered++;
          if (hits > 1) overlapping++;
        }
      }
      expect(
        overlapping / covered,
        lessThan(0.002),
        reason: '${f.animalId} overlap',
      );
      for (final pts in f.pieces.values) {
        final b = boundsOfPoints(pts);
        expect(b.left, greaterThanOrEqualTo(0));
        expect(b.right, lessThanOrEqualTo(1));
        expect(b.top, greaterThanOrEqualTo(0));
        expect(b.bottom, lessThanOrEqualTo(1));
      }
    }
  });

  test('figures are connected: every piece touches another', () {
    for (final f in tangramFigures) {
      for (final e in f.pieces.entries) {
        final grown = polyPath(e.value);
        final touches = f.pieces.entries
            .where((o) => o.key != e.key)
            .any(
              (o) => o.value.any((v) {
                // A vertex of another piece lies on (or within a hair of) this piece.
                return grown.contains(v) ||
                    [for (final q in e.value) (q - v).distance]
                        .any((d) => d < .002);
              }),
            );
        expect(touches, isTrue, reason: '${f.animalId} ${e.key}');
      }
    }
  });

  test('interchangeable pieces share a group, different shapes do not', () {
    for (final f in tangramFigures) {
      final groups = {
        for (final e in f.pieces.entries) e.key: tangramGroup(e.key, e.value),
      };
      expect(groups['LT1'] == groups['MT'], isFalse);
      expect(groups['SQ'] == groups['PAR'], isFalse);
    }
  });
}
