import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/difficulty.dart';

void main() {
  test('every game gets 1:30 on Beginner, Easy and Medium', () {
    for (final d in [Difficulty.beginner, Difficulty.easy, Difficulty.medium]) {
      expect(DifficultyRules.timeLimit(d), const Duration(seconds: 90));
    }
  });

  test('the jigsaw time grows with its piece count', () {
    Duration t(int n) =>
        DifficultyRules.timeLimit(Difficulty.easy, jigsawPieces: n);
    expect(t(9), const Duration(seconds: 90));
    expect(t(16), const Duration(seconds: 90));
    expect(t(25) > t(16), isTrue);
    expect(t(40) > t(25), isTrue);
  });
}
