import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/shared/controllers/picture_shuffle.dart';

void main() {
  test('every picture is dealt once before any repeats', () {
    final shuffle = PictureShuffle(random: math.Random(1));
    for (var round = 0; round < 6; round++) {
      final dealt = [for (var i = 0; i < 14; i++) shuffle.next(14)];
      expect(dealt.toSet().length, 14, reason: 'round $round: $dealt');
      expect(dealt.every((i) => i >= 0 && i < 14), isTrue);
    }
  });

  test(
    'a new round never starts with the picture that just ended the last',
    () {
      for (var seed = 0; seed < 200; seed++) {
        final shuffle = PictureShuffle(random: math.Random(seed));
        var previous = -1;
        for (var i = 0; i < 14 * 5; i++) {
          final n = shuffle.next(14);
          expect(n, isNot(previous), reason: 'seed $seed, pick $i');
          previous = n;
        }
      }
    },
  );

  test('different sessions deal in different orders', () {
    final a = PictureShuffle(random: math.Random(3));
    final b = PictureShuffle(random: math.Random(4));
    expect([
      for (var i = 0; i < 14; i++) a.next(14),
    ], isNot([for (var i = 0; i < 14; i++) b.next(14)]));
  });

  test('copes with one picture and with a changing picture count', () {
    final shuffle = PictureShuffle(random: math.Random(2));
    expect(shuffle.next(1), 0);
    expect(shuffle.next(0), 0);
    final first = [for (var i = 0; i < 4; i++) shuffle.next(4)];
    expect(first.toSet().length, 4);
    final more = [for (var i = 0; i < 9; i++) shuffle.next(9)];
    expect(more.toSet().length, 9);
  });
}
