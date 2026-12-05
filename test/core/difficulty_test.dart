import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/difficulty.dart';

void main() {
  test('jigsaw presets match the brief', () {
    expect(
      [for (final d in Difficulty.values) DifficultyRules.jigsawPieces(d)],
      [6, 9, 16, 25, 40],
    );
  });

  test('all supported piece counts are available', () {
    expect(
      {for (final s in jigsawSizes) s.pieces},
      {4, 6, 9, 12, 16, 20, 25, 30, 36, 40, 48},
    );
    for (final s in jigsawSizes) {
      expect(s.rows * s.cols, s.pieces);
      expect(jigsawSizeFor(s.pieces).pieces, s.pieces);
    }
  });

  test('difficulty only ever makes things harder', () {
    for (var i = 1; i < Difficulty.values.length; i++) {
      final a = Difficulty.values[i - 1], b = Difficulty.values[i];
      expect(
        DifficultyRules.snapTolerance(b),
        lessThan(DifficultyRules.snapTolerance(a)),
      );
      expect(
        DifficultyRules.stripCount(b),
        greaterThanOrEqualTo(DifficultyRules.stripCount(a)),
      );
      expect(
        DifficultyRules.matchItems(b),
        greaterThan(DifficultyRules.matchItems(a)),
      );
      expect(
        DifficultyRules.forestObjects(b),
        greaterThan(DifficultyRules.forestObjects(a)),
      );
      expect(
        DifficultyRules.missing(b).missing,
        greaterThanOrEqualTo(DifficultyRules.missing(a).missing),
      );
    }
  });
}
