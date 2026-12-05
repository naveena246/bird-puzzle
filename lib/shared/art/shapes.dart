import 'dart:math' as math;
import 'dart:ui';

/// Vector building blocks used by every illustrated character and icon.
/// All art lives in a 100x100 design frame so scaling is trivial.

Path oval(double cx, double cy, double rx, double ry) => Path()
  ..addOval(
    Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
  );

Path rrect(double l, double t, double r, double b, double rad) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(rad)));

Path poly(List<Offset> p) {
  final path = Path()..moveTo(p.first.dx, p.first.dy);
  for (final o in p.skip(1)) {
    path.lineTo(o.dx, o.dy);
  }
  return path..close();
}

/// Smooth closed (or open) curve through points (Catmull-Rom -> cubic Bezier).
Path smooth(List<Offset> pts, {bool closed = true}) {
  final n = pts.length;
  final path = Path()..moveTo(pts[0].dx, pts[0].dy);
  Offset at(int i) => closed ? pts[(i % n + n) % n] : pts[i.clamp(0, n - 1)];
  final segs = closed ? n : n - 1;
  for (var i = 0; i < segs; i++) {
    final p0 = at(i - 1), p1 = at(i), p2 = at(i + 1), p3 = at(i + 2);
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  if (closed) path.close();
  return path;
}

/// A tapered limb from (x, top) down to (x, bottom).
Path limb(
  double x,
  double top,
  double bottom,
  double wTop,
  double wBottom, {
  double lean = 0,
}) {
  return smooth([
    Offset(x - wTop / 2, top),
    Offset(x + wTop / 2, top),
    Offset(x + wBottom / 2 + lean, bottom - 2),
    Offset(x + wBottom / 2 + 1 + lean, bottom),
    Offset(x - wBottom / 2 - 1 + lean, bottom),
    Offset(x - wBottom / 2 + lean, bottom - 2),
  ]);
}

Path ring(double cx, double cy, double r) => oval(cx, cy, r, r);

Path star(double cx, double cy, double r1, double r2, int points) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? r1 : r2;
    final a = -math.pi / 2 + i * math.pi / points;
    final o = Offset(cx + r * math.cos(a), cy + r * math.sin(a));
    i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
  }
  return path..close();
}

Color darken(Color c, double t) => Color.lerp(c, const Color(0xFF1B120B), t)!;
Color lighten(Color c, double t) => Color.lerp(c, const Color(0xFFFFF8E9), t)!;
