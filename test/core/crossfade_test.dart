import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/audio/audio_service.dart';

void main() {
  test('crossfade starts all-out and ends all-in', () {
    final a = crossfadeVolumes(0), b = crossfadeVolumes(1);
    expect(a.out, closeTo(1, 1e-9));
    expect(a.inn, closeTo(0, 1e-9));
    expect(b.out, closeTo(0, 1e-9));
    expect(b.inn, closeTo(1, 1e-9));
  });

  test('equal power: no dip in loudness half way through the blend', () {
    for (var i = 0; i <= 20; i++) {
      final v = crossfadeVolumes(i / 20);
      expect(v.out * v.out + v.inn * v.inn, closeTo(1, 1e-9));
    }
  });

  test('out of range input is held at the ends', () {
    expect(crossfadeVolumes(-1).inn, closeTo(0, 1e-9));
    expect(crossfadeVolumes(2).out, closeTo(0, 1e-9));
  });
}
