import 'dart:ui';

import 'shapes.dart';

/// One painted shape. [detail] shapes (spots, stripes, eyes) are omitted from silhouettes.
class Shape {
  const Shape(
    this.path,
    this.color, {
    this.detail = false,
    this.outline = true,
    this.strokeOnly = false,
    this.strokeWidth = 1.2,
  });
  final Path path;
  final Color color;
  final bool detail;
  final bool outline;
  final bool strokeOnly;
  final double strokeWidth;
}

/// A separable body part (head, body, legs, tail, extra). Everything lives in
/// the shared 100x100 frame, so the "anchor point" of a part is simply its own
/// position: snapping a part to (0,0) offset reassembles the animal exactly.
class Part {
  const Part(this.id, this.z, this.shapes);
  final String id;
  final int z;
  final List<Shape> shapes;

  Rect get bounds {
    Rect? r;
    for (final s in shapes) {
      if (s.detail) continue;
      final b = s.path.getBounds();
      r = r == null ? b : r.expandToInclude(b);
    }
    return r ?? Rect.zero;
  }
}

/// Paints [Shape]s with a soft hand-painted look: vertical wash gradient,
/// darker ink-like outline and slight transparency variation.
class Brush {
  Brush(this.canvas, {this.silhouette});
  final Canvas canvas;
  final Color? silhouette;

  void paintPart(Part part) {
    for (final s in part.shapes) {
      draw(s);
    }
  }

  void draw(Shape s) {
    if (s.detail && silhouette != null) return;
    final b = s.path.getBounds();
    if (silhouette != null) {
      if (s.strokeOnly) {
        canvas.drawPath(
          s.path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s.strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = silhouette!,
        );
      } else {
        canvas.drawPath(s.path, Paint()..color = silhouette!);
      }
      return;
    }
    if (s.strokeOnly) {
      canvas.drawPath(
        s.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = s.color,
      );
      return;
    }
    final fill = Paint()
      ..shader = Gradient.linear(
        b.topCenter,
        b.bottomCenter,
        [lighten(s.color, 0.16), s.color, darken(s.color, 0.10)],
        const [0, 0.5, 1],
      );
    canvas.drawPath(s.path, fill);
    if (s.outline) {
      canvas.drawPath(
        s.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.strokeWidth
          ..strokeJoin = StrokeJoin.round
          ..color = darken(s.color, 0.42).withValues(alpha: 0.85),
      );
    }
  }
}
