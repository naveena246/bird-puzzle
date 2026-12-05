import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/difficulty.dart';
import 'package:gir_puzzle/engines/image_puzzle/grid_engines.dart';

void main() {
  test('tile swap never starts solved and a swap sequence can solve it', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 40; seed++) {
        final (c, r) = DifficultyRules.tileGrid(d);
        final e = TileSwapEngine(cols: c, rows: r, seed: seed);
        expect(e.isComplete, isFalse, reason: '$d seed $seed');
        var guard = 0;
        while (!e.isComplete && guard++ < 200) {
          final h = e.hint()!;
          e.swap(h.$1, h.$2);
        }
        expect(e.isComplete, isTrue);
      }
    }
  });

  test('strip puzzle never starts solved and is solvable', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 40; seed++) {
        final n = DifficultyRules.stripCount(d);
        final e = StripEngine(count: n, horizontal: seed.isEven, seed: seed);
        expect(e.isComplete, isFalse);
        var guard = 0;
        while (!e.isComplete && guard++ < 100) {
          final h = e.hint()!;
          e.swap(h.$1, h.$2);
        }
        expect(e.isComplete, isTrue);
      }
    }
  });

  test('rotate & arrange needs both position and rotation', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 40; seed++) {
        final (c, r) = DifficultyRules.rotateGrid(d);
        final e = RotateEngine(
          cols: c,
          rows: r,
          rotationChoices: DifficultyRules.rotationChoices(d),
          seed: seed,
        );
        expect(e.isComplete, isFalse);
        expect(
          e.rotation.any((x) => x != 0),
          isTrue,
          reason: 'at least one tile must need turning',
        );
        // Solve: fix positions, then rotations.
        var guard = 0;
        while (guard++ < 500 && !e.isComplete) {
          final p = e.hintPosition()!;
          if (e.arrangement[p] != p) {
            e.swap(p, e.arrangement.indexOf(p));
          } else {
            e.rotate(p);
          }
        }
        expect(e.isComplete, isTrue, reason: '$d seed $seed');
      }
    }
  });

  test('rotate: swapping carries the rotation with the tile', () {
    final e = RotateEngine(
      cols: 2,
      rows: 2,
      rotationChoices: const [0, 1, 2, 3],
      seed: 4,
    );
    final tile = e.arrangement[0], rot = e.rotation[0];
    e.swap(0, 3);
    expect(e.arrangement[3], tile);
    expect(e.rotation[3], rot);
  });

  test(
    'missing pieces: right piece fills, wrong piece and distractor do not',
    () {
      for (final d in Difficulty.values) {
        final r = DifficultyRules.missing(d);
        final e = MissingEngine(
          cols: r.cols,
          rows: r.rows,
          missing: r.missing,
          distractors: r.distractors,
          seed: 9,
        );
        expect(e.holes.length, r.missing);
        expect(e.tray.length, r.missing + r.distractors);
        if (r.distractors > 0) {
          final decoy = e.tray.firstWhere(e.isDistractor);
          expect(e.tryPlace(decoy, e.holes.first), isFalse);
        }
        expect(e.tryPlace(e.holes.first, e.holes.last), e.holes.length == 1);
        for (final h in e.holes) {
          e.tryPlace(h, h);
        }
        expect(e.isComplete, isTrue);
      }
    },
  );

  test('double trouble: pieces only fit their own board and cell', () {
    final e = DoubleEngine(cols: 2, rows: 2, seed: 2);
    expect(e.total, 8);
    expect(e.tryPlace(0, 1, 0), isFalse, reason: 'wrong board');
    expect(e.tryPlace(0, 0, 1), isFalse, reason: 'wrong cell');
    expect(e.tryPlace(0, 0, 0), isTrue);
    for (var id = 0; id < 8; id++) {
      e.tryPlace(id, e.boardOf(id), e.cellOf(id));
    }
    expect(e.isComplete, isTrue);
  });
}
