import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// One cut of a painted animal: [src] is its box in the painting's pixels and
/// [center] is where it belongs on a square, normalised (0..1) board.
class AnimalCut {
  const AnimalCut(this.id, this.src, this.center);
  final String id;
  final Rect src;
  final Offset center;
}

/// The animal's cut-out split into about [target] pieces.
class AnimalCuts {
  const AnimalCuts(this.art, this.pieces);

  /// Box of the animal's visible pixels.
  final Rect art;
  final List<AnimalCut> pieces;
}

/// Cuts RGBA pixels ([rgba], [w] x [h]) into about [target] pieces on a grid
/// laid over the animal's visible pixels. Empty grid cells are dropped. A cell
/// with only a sliver of the animal in it (a tail tip, an ear) is joined to its
/// nearest neighbour instead of being dropped or offered as a speck, so every
/// visible pixel belongs to some piece.
AnimalCuts cutAnimal(ByteData rgba, int w, int h, int target) {
  bool solid(int x, int y) => rgba.getUint8((y * w + x) * 4 + 3) > 24;

  var x0 = w, y0 = h, x1 = 0, y1 = 0;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (!solid(x, y)) continue;
      x0 = math.min(x0, x);
      x1 = math.max(x1, x + 1);
      y0 = math.min(y0, y);
      y1 = math.max(y1, y + 1);
    }
  }
  final box = Rect.fromLTRB(
    x0.toDouble(),
    y0.toDouble(),
    x1.toDouble(),
    y1.toDouble(),
  );

  final aspect = box.width / box.height;
  final cols = math.max(2, math.sqrt(target * aspect).round());
  final rows = math.max(2, (target / cols).ceil());

  // Each non-empty cell: trimmed box and how much of the animal is in it.
  final cells = <({Rect src, int count, int area})>[];
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final cx0 = (box.left + box.width * c / cols).floor();
      final cx1 = (box.left + box.width * (c + 1) / cols).ceil();
      final cy0 = (box.top + box.height * r / rows).floor();
      final cy1 = (box.top + box.height * (r + 1) / rows).ceil();
      var count = 0, tx0 = cx1, ty0 = cy1, tx1 = cx0, ty1 = cy0;
      for (var y = cy0; y < math.min(cy1, h); y++) {
        for (var x = cx0; x < math.min(cx1, w); x++) {
          if (!solid(x, y)) continue;
          count++;
          tx0 = math.min(tx0, x);
          tx1 = math.max(tx1, x + 1);
          ty0 = math.min(ty0, y);
          ty1 = math.max(ty1, y + 1);
        }
      }
      if (count == 0) continue;
      cells.add((
        src: Rect.fromLTRB(
          tx0.toDouble(),
          ty0.toDouble(),
          tx1.toDouble(),
          ty1.toDouble(),
        ),
        count: count,
        area: (cx1 - cx0) * (cy1 - cy0),
      ));
    }
  }

  bool sliver(({Rect src, int count, int area}) c) =>
      c.count < math.max(60, c.area * .06);
  final keep = [
    for (final c in cells)
      if (!sliver(c)) c.src,
  ];
  if (keep.isEmpty) keep.add(box);
  for (final c in cells.where(sliver)) {
    // Join the nearest piece that is big enough.
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < keep.length; i++) {
      final d = (keep[i].center - c.src.center).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    keep[best] = keep[best].expandToInclude(c.src);
  }

  final fit = 1 / math.max(box.width, box.height);
  return AnimalCuts(box, [
    for (var i = 0; i < keep.length; i++)
      AnimalCut(
        'p$i',
        keep[i],
        Offset(
          .5 + (keep[i].center.dx - box.center.dx) * fit,
          .5 + (keep[i].center.dy - box.center.dy) * fit,
        ),
      ),
  ]);
}
