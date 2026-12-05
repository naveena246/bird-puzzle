import 'dart:math' as math;
import 'dart:ui' as ui;

import 'jigsaw_geometry.dart';

/// A rendered jigsaw piece: bitmap plus the board-space rect it covers
/// (the piece's bounds including its tabs).
class PieceVisual {
  const PieceVisual(this.image, this.bounds);
  final ui.Image image;
  final ui.Rect bounds;
}

/// Rasterises one piece (image clipped by its tab/socket path) once, so
/// dragging only ever blits a cached bitmap. [ppu] = physical pixels per board unit.
Future<PieceVisual> renderJigsawPiece({
  required ui.Image source,
  required ui.Rect sourceCrop,
  required JigsawGeometry geometry,
  required int row,
  required int col,
  required double ppu,
}) async {
  final path = geometry.piecePath(row, col);
  final bounds = path.getBounds().inflate(2);
  final w = math.max(1, (bounds.width * ppu).ceil());
  final h = math.max(1, (bounds.height * ppu).ceil());
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.scale(ppu);
  canvas.translate(-bounds.left, -bounds.top);
  canvas.save();
  canvas.clipPath(path, doAntiAlias: true);
  canvas.drawImageRect(
    source,
    sourceCrop,
    ui.Rect.fromLTWH(0, 0, geometry.boardWidth, geometry.boardHeight),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  canvas.restore();
  // Cut line: soft shadow edge + light bevel so the interlocking shape reads clearly.
  final px = 1 / ppu;
  canvas.drawPath(
    path,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = px * 2.2
      ..color = const ui.Color(0x66000000),
  );
  canvas.drawPath(
    path.shift(ui.Offset(-px * .8, -px * .8)),
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = px * 1.1
      ..color = const ui.Color(0x55FFFFFF),
  );
  final image = await rec.endRecording().toImage(w, h);
  return PieceVisual(image, bounds);
}
