import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/games/build_animal/animal_cut.dart';
import 'package:gir_puzzle/shared/art/animal_figure.dart';

/// Build the Animal cuts every painted animal at every piece count. Whatever
/// the animal's shape (the crocodile is very wide), the pieces must give back
/// the whole picture and each one must be big enough to pick up.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const counts = [4, 6, 9, 12, 16];

  for (final id in paintedAnimals) {
    testWidgets('$id: pieces rebuild the whole animal', (t) async {
      await t.runAsync(() async {
        final bytes = File('assets/art/animals/$id.png').readAsBytesSync();
        final img = (await (await ui.instantiateImageCodec(
          bytes,
        )).getNextFrame()).image;
        final rgba = (await img.toByteData())!;
        final w = img.width, h = img.height;

        for (final n in counts) {
          final cut = cutAnimal(rgba, w, h, n);
          final why = '$id with $n pieces';
          expect(cut.pieces.length, greaterThanOrEqualTo(3), reason: why);
          expect(cut.pieces.length, lessThanOrEqualTo(n + 4), reason: why);

          // Every visible pixel lies inside at least one piece.
          var solid = 0, lost = 0;
          for (var y = 0; y < h; y++) {
            for (var x = 0; x < w; x++) {
              if (rgba.getUint8((y * w + x) * 4 + 3) <= 24) continue;
              solid++;
              final p = ui.Offset(x + .5, y + .5);
              if (!cut.pieces.any((c) => c.src.contains(p))) lost++;
            }
          }
          expect(lost, 0, reason: '$why lost $lost of $solid pixels');

          for (final c in cut.pieces) {
            // On the square board, and a size a finger can pick up: at least
            // 3% of the animal's long side each way.
            expect(c.center.dx, inInclusiveRange(0, 1), reason: why);
            expect(c.center.dy, inInclusiveRange(0, 1), reason: why);
            final long = cut.art.longestSide;
            expect(
              c.src.width,
              greaterThanOrEqualTo(long * .03),
              reason: '$why ${c.id}',
            );
            expect(
              c.src.height,
              greaterThanOrEqualTo(long * .03),
              reason: '$why ${c.id}',
            );
          }
          // Distinct drop points, so one piece cannot be mistaken for another.
          for (var i = 0; i < cut.pieces.length; i++) {
            for (var j = i + 1; j < cut.pieces.length; j++) {
              expect(
                (cut.pieces[i].center - cut.pieces[j].center).distance,
                greaterThan(.02),
                reason:
                    '$why: ${cut.pieces[i].id} and ${cut.pieces[j].id} overlap',
              );
            }
          }
        }
      });
    });
  }
}
