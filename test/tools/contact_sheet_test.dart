import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/shared/art/animal_figure.dart';

/// Developer tool: renders every animal (full + silhouette) to /tmp/contact.png
/// so the illustration set can be reviewed. Run with: flutter test test/tools
void main() {
  testWidgets('contact sheet', (tester) async {
    await tester.runAsync(() async {
      const ids = [
        'lion',
        'leopard',
        'chital',
        'sambar',
        'nilgai',
        'hyena',
        'jackal',
        'peafowl',
        'langur',
        'mugger',
      ];
      const cell = 240.0;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        const ui.Rect.fromLTWH(0, 0, cell * 5, cell * 4),
        ui.Paint()..color = const ui.Color(0xFFF5E8CB),
      );
      for (var i = 0; i < ids.length; i++) {
        final col = i % 5, row = i ~/ 5;
        c.save();
        c.translate(col * cell, row * cell * 2);
        AnimalPainter(ids[i]).paint(c, const ui.Size(cell, cell));
        c.translate(0, cell);
        AnimalPainter(
          ids[i],
          silhouette: const ui.Color(0xFF3E2B20),
        ).paint(c, const ui.Size(cell, cell));
        c.restore();
      }
      final img = await rec.endRecording().toImage(
        (cell * 5).toInt(),
        (cell * 4).toInt(),
      );
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/contact.png').writeAsBytesSync(bd!.buffer.asUint8List());
    });
  });
}
