import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'animal_art.dart';
import 'part.dart';
import 'shapes.dart';

/// Footprint illustrations, anatomically distinct per animal family.
class FootprintPainter extends CustomPainter {
  FootprintPainter(this.animalId, {this.color = const Color(0xFF5A4030)});
  final String animalId;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final fill = Paint()..color = color;
    final soft = Paint()..color = color.withValues(alpha: .85);
    void shape(Path p, [Paint? paint]) => canvas.drawPath(p, paint ?? fill);
    switch (animalId) {
      case 'lion': // big round pad with 4 broad toes, no claws
        shape(
          smooth([
            const Offset(30, 66),
            const Offset(38, 54),
            const Offset(62, 54),
            const Offset(70, 66),
            const Offset(62, 80),
            const Offset(50, 84),
            const Offset(38, 80),
          ]),
        );
        for (final t in const [
          Offset(24, 46),
          Offset(40, 32),
          Offset(60, 32),
          Offset(76, 46),
        ]) {
          shape(oval(t.dx, t.dy, 9, 11));
        }
      case 'leopard': // smaller, neater, M-lobed pad
        shape(
          smooth([
            const Offset(34, 68),
            const Offset(40, 58),
            const Offset(50, 62),
            const Offset(60, 58),
            const Offset(66, 68),
            const Offset(58, 78),
            const Offset(42, 78),
          ]),
        );
        for (final t in const [
          Offset(30, 48),
          Offset(42, 38),
          Offset(58, 38),
          Offset(70, 48),
        ]) {
          shape(oval(t.dx, t.dy, 6.8, 8.2));
        }
      case 'chital': // narrow cloven hoof
        for (final dx in const [-8.0, 8.0]) {
          shape(
            smooth([
              Offset(50 + dx * .6, 18),
              Offset(50 + dx * 1.7, 40),
              Offset(50 + dx * 1.5, 78),
              Offset(50 + dx * .2, 80),
              Offset(50 + dx * .3, 40),
            ]),
          );
        }
        shape(oval(40, 88, 3, 3));
        shape(oval(60, 88, 3, 3));
      case 'sambar': // big heavy hoof with dewclaws
        for (final dx in const [-11.0, 11.0]) {
          shape(
            smooth([
              Offset(50 + dx * .5, 14),
              Offset(50 + dx * 1.9, 42),
              Offset(50 + dx * 1.6, 78),
              Offset(50 + dx * .1, 80),
              Offset(50 + dx * .2, 42),
            ]),
          );
        }
        shape(oval(33, 90, 4, 3.2));
        shape(oval(67, 90, 4, 3.2));
      case 'nilgai': // broad rounded hoof
        for (final dx in const [-12.0, 12.0]) {
          shape(
            smooth([
              Offset(50 + dx * .4, 20),
              Offset(50 + dx * 2.1, 44),
              Offset(50 + dx * 1.7, 74),
              Offset(50 + dx * .1, 76),
              Offset(50 + dx * .15, 44),
            ]),
          );
        }
      case 'hyena': // blunt claws, sloping pad
        shape(
          smooth([
            const Offset(32, 70),
            const Offset(42, 58),
            const Offset(60, 58),
            const Offset(68, 72),
            const Offset(58, 84),
            const Offset(42, 84),
          ]),
        );
        for (final t in const [
          Offset(28, 50),
          Offset(42, 38),
          Offset(58, 38),
          Offset(72, 50),
        ]) {
          shape(oval(t.dx, t.dy, 6.8, 8.6));
          canvas.drawPath(
            poly([
              Offset(t.dx - 2.4, t.dy - 8),
              Offset(t.dx, t.dy - 14),
              Offset(t.dx + 2.4, t.dy - 8),
            ]),
            soft,
          );
        }
      case 'jackal': // slim oval, sharper claws
        shape(
          smooth([
            const Offset(38, 70),
            const Offset(44, 62),
            const Offset(56, 62),
            const Offset(62, 70),
            const Offset(56, 80),
            const Offset(44, 80),
          ]),
        );
        for (final t in const [
          Offset(32, 52),
          Offset(43, 40),
          Offset(57, 40),
          Offset(68, 52),
        ]) {
          shape(oval(t.dx, t.dy, 5.2, 7));
          canvas.drawPath(
            poly([
              Offset(t.dx - 1.6, t.dy - 6),
              Offset(t.dx, t.dy - 14),
              Offset(t.dx + 1.6, t.dy - 6),
            ]),
            soft,
          );
        }
      case 'peafowl': // 3 forward toes + 1 back
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(50, 56), const Offset(50, 14), stroke);
        canvas.drawLine(const Offset(48, 58), const Offset(22, 28), stroke);
        canvas.drawLine(const Offset(52, 58), const Offset(78, 28), stroke);
        canvas.drawLine(const Offset(50, 60), const Offset(50, 88), stroke);
        shape(oval(50, 58, 6, 6));
      case 'langur': // tiny hand: palm + 5 fingers
        shape(oval(50, 68, 17, 14));
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(36, 62), const Offset(26, 30), stroke);
        canvas.drawLine(const Offset(44, 58), const Offset(40, 20), stroke);
        canvas.drawLine(const Offset(54, 58), const Offset(56, 18), stroke);
        canvas.drawLine(const Offset(63, 62), const Offset(72, 28), stroke);
        canvas.drawLine(const Offset(66, 72), const Offset(84, 56), stroke);
      case 'mugger': // long splayed toes + tail drag
        shape(oval(46, 54, 11, 10));
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.6
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 5; i++) {
          final a = (-150 + i * 30) * math.pi / 180;
          canvas.drawLine(
            Offset(46, 54),
            Offset(46 + 34 * math.cos(a), 54 + 34 * math.sin(a)),
            stroke,
          );
        }
        final drag = Path()
          ..moveTo(46, 66)
          ..quadraticBezierTo(30, 82, 52, 88)
          ..quadraticBezierTo(70, 94, 90, 84);
        canvas.drawPath(
          drag,
          Paint()
            ..color = color.withValues(alpha: .55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.4
            ..strokeCap = StrokeCap.round,
        );
      default:
        shape(oval(50, 55, 20, 20));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FootprintPainter old) =>
      old.animalId != animalId || old.color != color;
}

/// Illustrated foods (non-graphic) for the feeding game.
class FoodPainter extends CustomPainter {
  FoodPainter(this.foodId);
  final String foodId;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final brush = Brush(canvas);
    void s(
      Path p,
      Color c, {
      bool outline = true,
      bool stroke = false,
      double w = 1.2,
    }) => brush.draw(
      Shape(p, c, outline: outline, strokeOnly: stroke, strokeWidth: w),
    );
    const leafG = Color(0xFF6E9B45), leafD = Color(0xFF4F7A34);
    switch (foodId) {
      case 'grass':
        for (var i = 0; i < 9; i++) {
          final x = 18 + i * 8.5;
          final h = 38.0 + (i % 3) * 14;
          s(
            Path()
              ..moveTo(x, 88)
              ..quadraticBezierTo(
                x + (i.isEven ? -6 : 6),
                88 - h / 2,
                x + (i.isEven ? -10 : 10),
                88 - h,
              ),
            i % 2 == 0 ? leafG : leafD,
            stroke: true,
            w: 4,
          );
        }
      case 'leaves':
        s(
          smooth([
            const Offset(50, 14),
            const Offset(76, 38),
            const Offset(70, 70),
            const Offset(50, 88),
            const Offset(30, 70),
            const Offset(24, 38),
          ]),
          leafG,
        );
        s(
          Path()
            ..moveTo(50, 20)
            ..lineTo(50, 90),
          leafD,
          stroke: true,
          w: 2,
        );
        for (final y in const [38.0, 54.0, 70.0]) {
          s(
            Path()
              ..moveTo(50, y)
              ..lineTo(34, y - 8)
              ..moveTo(50, y)
              ..lineTo(66, y - 8),
            leafD,
            stroke: true,
            w: 1.4,
          );
        }
      case 'fruit':
        for (final o in const [
          Offset(36, 56),
          Offset(62, 52),
          Offset(50, 72),
        ]) {
          s(oval(o.dx, o.dy, 14, 14), const Color(0xFFC8452E));
          s(
            oval(o.dx - 4, o.dy - 5, 3.6, 2.6),
            const Color(0xFFF2A07B),
            outline: false,
          );
        }
        s(
          Path()
            ..moveTo(48, 46)
            ..quadraticBezierTo(50, 28, 62, 22),
          const Color(0xFF5B7A3A),
          stroke: true,
          w: 2.6,
        );
        s(
          smooth([
            const Offset(60, 24),
            const Offset(74, 20),
            const Offset(70, 32),
          ]),
          leafG,
        );
      case 'flowers':
        for (final o in const [
          Offset(36, 42),
          Offset(64, 40),
          Offset(50, 66),
        ]) {
          for (var i = 0; i < 5; i++) {
            final a = i * 2 * math.pi / 5;
            s(
              oval(o.dx + 9 * math.cos(a), o.dy + 9 * math.sin(a), 7, 7),
              const Color(0xFFE9742C),
            );
          }
          s(oval(o.dx, o.dy, 4.6, 4.6), const Color(0xFFF4C542));
        }
      case 'seeds':
        for (final o in const [
          Offset(32, 56),
          Offset(50, 44),
          Offset(66, 58),
          Offset(44, 70),
          Offset(60, 76),
          Offset(30, 74),
        ]) {
          s(oval(o.dx, o.dy, 7, 4.4), const Color(0xFFC79A4B));
          s(
            oval(o.dx - 1.5, o.dy - 1.4, 2.6, 1.2),
            const Color(0xFFE6C98B),
            outline: false,
          );
        }
      case 'insects':
        s(oval(50, 56, 17, 22), const Color(0xFF3F5A2E));
        s(
          Path()
            ..moveTo(50, 36)
            ..lineTo(50, 78),
          const Color(0xFF243818),
          stroke: true,
          w: 1.6,
        );
        s(oval(50, 32, 8, 7), const Color(0xFF243818));
        for (final dy in const [48.0, 58.0, 68.0]) {
          s(
            Path()
              ..moveTo(34, dy)
              ..lineTo(18, dy - 6)
              ..moveTo(66, dy)
              ..lineTo(82, dy - 6),
            const Color(0xFF243818),
            stroke: true,
            w: 2,
          );
        }
        s(
          Path()
            ..moveTo(46, 26)
            ..quadraticBezierTo(40, 14, 34, 12)
            ..moveTo(54, 26)
            ..quadraticBezierTo(60, 14, 66, 12),
          const Color(0xFF243818),
          stroke: true,
          w: 1.6,
        );
      case 'fish':
        s(
          smooth([
            const Offset(14, 52),
            const Offset(30, 36),
            const Offset(54, 34),
            const Offset(72, 46),
            const Offset(72, 58),
            const Offset(54, 68),
            const Offset(30, 66),
          ]),
          const Color(0xFF6C9DAB),
        );
        s(
          poly([
            const Offset(70, 52),
            const Offset(90, 36),
            const Offset(86, 52),
            const Offset(90, 68),
          ]),
          const Color(0xFF4F7F8F),
        );
        s(oval(28, 48, 2.6, 2.6), const Color(0xFF1F2A2E), outline: false);
        s(
          smooth([
            const Offset(40, 56),
            const Offset(52, 50),
            const Offset(60, 58),
            const Offset(48, 64),
          ]),
          const Color(0xFFB7D4DC),
          outline: false,
        );
      case 'prey': // deer & antelope — shown as the chital character on a badge
        s(oval(50, 50, 40, 40), const Color(0xFFDFC9A1));
        canvas.save();
        canvas.translate(10, 12);
        canvas.scale(.8);
        final vp = AnimalArt.boundsOf('chital').inflate(2);
        final sc = math.min(100 / vp.width, 100 / vp.height);
        canvas.scale(sc);
        canvas.translate(-vp.left, -vp.top);
        for (final p in AnimalArt.parts('chital')) {
          brush.paintPart(p);
        }
        canvas.restore();
      case 'smallPrey': // a little hare-like animal
        s(
          smooth([
            const Offset(22, 66),
            const Offset(34, 52),
            const Offset(56, 50),
            const Offset(72, 62),
            const Offset(68, 76),
            const Offset(40, 80),
          ]),
          const Color(0xFFB59468),
        );
        s(
          smooth([
            const Offset(62, 54),
            const Offset(72, 46),
            const Offset(82, 54),
            const Offset(78, 64),
            const Offset(66, 64),
          ]),
          const Color(0xFFB59468),
        );
        s(
          smooth([
            const Offset(66, 48),
            const Offset(66, 20),
            const Offset(72, 22),
            const Offset(72, 46),
          ]),
          const Color(0xFFB59468),
        );
        s(
          smooth([
            const Offset(74, 48),
            const Offset(78, 24),
            const Offset(84, 28),
            const Offset(80, 50),
          ]),
          const Color(0xFFB59468),
        );
        s(oval(72, 56, 1.6, 1.6), const Color(0xFF2A1A10), outline: false);
        s(oval(24, 68, 5, 5), const Color(0xFFF5E8CB));
      case 'carrion': // a plain bone: leftovers, non-graphic
        s(
          Path()
            ..moveTo(26, 70)
            ..lineTo(74, 30),
          const Color(0xFFD2B887),
          stroke: true,
          w: 9,
        );
        for (final o in const [
          Offset(24, 62),
          Offset(30, 74),
          Offset(70, 26),
          Offset(76, 38),
        ]) {
          s(oval(o.dx, o.dy, 6, 6), const Color(0xFFD2B887));
        }
      default:
        s(oval(50, 50, 24, 24), const Color(0xFFC79A4B));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FoodPainter old) => old.foodId != foodId;
}

/// Painted habitats of Gir. [animate] adds a gentle sway phase (0..1).
class HabitatPainter extends CustomPainter {
  HabitatPainter(this.habitat, {this.phase = 0});
  final String habitat; // woodland, grassland, scrub, rocky, water
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 100, size.height / 100);
    HabitatArt.paint(canvas, habitat, phase);
    canvas.restore();
  }

  @override
  bool shouldRepaint(HabitatPainter old) =>
      old.habitat != habitat || old.phase != phase;
}

abstract final class HabitatArt {
  static final _brush = Paint();

  static void sky(
    Canvas c, {
    Color top = const Color(0xFFBFD9DE),
    Color bottom = const Color(0xFFF7E7B9),
    double to = 62,
  }) {
    c.drawRect(
      Rect.fromLTWH(0, 0, 100, to),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, to), [
          top,
          bottom,
        ]),
    );
  }

  static void ground(Canvas c, Color top, Color bottom, {double from = 60}) {
    c.drawRect(
      Rect.fromLTWH(0, from, 100, 100 - from),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, from), const Offset(0, 100), [
          top,
          bottom,
        ]),
    );
  }

  static void hill(
    Canvas c,
    Color col,
    double baseY,
    double amp,
    double shift,
  ) {
    final p = Path()..moveTo(0, 100);
    for (var x = 0.0; x <= 100; x += 5) {
      p.lineTo(x, baseY - amp * (0.5 + 0.5 * math.sin((x + shift) / 14)));
    }
    p.lineTo(100, 100);
    c.drawPath(p..close(), Paint()..color = col);
  }

  static void tree(
    Canvas c,
    double x,
    double base,
    double h, {
    Color canopy = const Color(0xFF8DA84F),
    Color trunk = const Color(0xFF6A4A33),
    double sway = 0,
    bool acacia = false,
  }) {
    final b = Brush(c);
    b.draw(
      Shape(
        limb(x, base - h * .6, base, h * .13, h * .09),
        trunk,
        outline: false,
      ),
    );
    final sx = sway * h * .04;
    if (acacia) {
      b.draw(
        Shape(
          smooth([
            Offset(x - h * .42 + sx, base - h * .66),
            Offset(x - h * .1 + sx, base - h * .84),
            Offset(x + h * .3 + sx, base - h * .84),
            Offset(x + h * .46 + sx, base - h * .66),
            Offset(x + h * .1, base - h * .56),
            Offset(x - h * .3, base - h * .56),
          ]),
          canopy,
          outline: false,
        ),
      );
    } else {
      for (final o in [
        Offset(-.22, -.62),
        Offset(.2, -.66),
        Offset(0, -.82),
        Offset(-.05, -.58),
      ]) {
        b.draw(
          Shape(
            oval(x + o.dx * h + sx, base + o.dy * h, h * .27, h * .22),
            canopy,
            outline: false,
          ),
        );
      }
    }
  }

  static void rock(
    Canvas c,
    double x,
    double y,
    double w,
    double h, {
    Color col = const Color(0xFF9B8B72),
  }) {
    final b = Brush(c);
    b.draw(
      Shape(
        smooth([
          Offset(x, y),
          Offset(x + w * .1, y - h * .8),
          Offset(x + w * .5, y - h),
          Offset(x + w * .9, y - h * .7),
          Offset(x + w, y),
        ]),
        col,
        outline: false,
      ),
    );
    b.draw(
      Shape(
        smooth([
          Offset(x + w * .4, y - h * .95),
          Offset(x + w * .8, y - h * .7),
          Offset(x + w * .6, y - h * .5),
        ]),
        lighten(col, .25),
        detail: true,
        outline: false,
      ),
    );
  }

  static void grassTufts(
    Canvas c, {
    required int count,
    required double y0,
    required double y1,
    Color col = const Color(0xFFC9A94F),
    double phase = 0,
  }) {
    final p = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final x = (i * 37.3) % 100;
      final y = y0 + ((i * 53.7) % 100) / 100 * (y1 - y0);
      final sw = math.sin(phase * math.pi * 2 + i) * 1.2;
      c.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x - 1, y - 3, x - 2 + sw, y - 6)
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 1, y - 3, x + 2 + sw, y - 6),
        p,
      );
    }
  }

  static void paint(Canvas c, String habitat, double phase) {
    switch (habitat) {
      case 'woodland':
        sky(c, top: const Color(0xFFCFE3D6), bottom: const Color(0xFFF9E9B8));
        hill(c, const Color(0xFFB9C28A), 56, 8, 10);
        ground(c, const Color(0xFFC2A55F), const Color(0xFF9B7F45), from: 66);
        tree(
          c,
          18,
          78,
          46,
          canopy: const Color(0xFFE0B640),
          sway: math.sin(phase * 6.28),
        );
        tree(
          c,
          46,
          88,
          62,
          canopy: const Color(0xFF8DA84F),
          sway: math.sin(phase * 6.28 + 1),
        );
        tree(
          c,
          78,
          80,
          50,
          canopy: const Color(0xFFD1A63B),
          sway: math.sin(phase * 6.28 + 2),
        );
        tree(c, 92, 92, 40, canopy: const Color(0xFF7F9A47));
        grassTufts(c, count: 14, y0: 78, y1: 98);
      case 'grassland':
        sky(
          c,
          top: const Color(0xFFBFDDE6),
          bottom: const Color(0xFFFBEBC1),
          to: 56,
        );
        hill(c, const Color(0xFFCDB470), 56, 6, 30);
        ground(c, const Color(0xFFD9BC62), const Color(0xFFB99A45), from: 52);
        tree(
          c,
          76,
          66,
          36,
          canopy: const Color(0xFF6E9150),
          acacia: true,
          sway: math.sin(phase * 6.28),
        );
        grassTufts(
          c,
          count: 60,
          y0: 58,
          y1: 99,
          col: const Color(0xFFA68B35),
          phase: phase,
        );
        grassTufts(
          c,
          count: 28,
          y0: 70,
          y1: 99,
          col: const Color(0xFFE5CB7A),
          phase: phase,
        );
      case 'scrub':
        sky(
          c,
          top: const Color(0xFFC6DCE0),
          bottom: const Color(0xFFF5DDA8),
          to: 58,
        );
        hill(c, const Color(0xFFC8AD73), 60, 5, 55);
        ground(c, const Color(0xFFCDAA68), const Color(0xFFA98648), from: 56);
        for (final o in const [
          Offset(14, 78),
          Offset(40, 70),
          Offset(66, 84),
          Offset(88, 72),
          Offset(52, 94),
        ]) {
          final b = Brush(c);
          b.draw(
            Shape(
              smooth([
                Offset(o.dx - 12, o.dy),
                Offset(o.dx - 8, o.dy - 9),
                Offset(o.dx, o.dy - 12),
                Offset(o.dx + 9, o.dy - 8),
                Offset(o.dx + 12, o.dy),
              ]),
              const Color(0xFF7D8F4B),
              outline: false,
            ),
          );
        }
        tree(c, 24, 70, 22, canopy: const Color(0xFF6E8745), acacia: true);
        grassTufts(c, count: 18, y0: 66, y1: 98, col: const Color(0xFF8B7B3B));
      case 'rocky':
        sky(
          c,
          top: const Color(0xFFBFD7E2),
          bottom: const Color(0xFFF8E6B6),
          to: 58,
        );
        hill(c, const Color(0xFFB09A7A), 46, 12, 0);
        hill(c, const Color(0xFF8F7C5F), 60, 9, 40);
        ground(c, const Color(0xFFB8A27F), const Color(0xFF8E7A5A), from: 64);
        rock(c, 8, 82, 34, 26, col: const Color(0xFF9B8B72));
        rock(c, 46, 90, 40, 34, col: const Color(0xFF857359));
        rock(c, 70, 74, 24, 18, col: const Color(0xFFA9987D));
        tree(c, 86, 72, 20, canopy: const Color(0xFF7D9250), acacia: true);
      case 'water':
        sky(
          c,
          top: const Color(0xFFBFDDE6),
          bottom: const Color(0xFFF6E8BE),
          to: 44,
        );
        hill(c, const Color(0xFF9DB17A), 44, 6, 20);
        c.drawRect(
          const Rect.fromLTWH(0, 44, 100, 56),
          Paint()
            ..shader = ui.Gradient.linear(
              const Offset(0, 44),
              const Offset(0, 100),
              [const Color(0xFF8DBBC7), const Color(0xFF4F8497)],
            ),
        );
        final w = Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final y = 54 + i * 5.5, x = (i * 31 + phase * 20) % 80;
          c.drawPath(
            Path()
              ..moveTo(x, y)
              ..quadraticBezierTo(x + 6, y - 1.5, x + 12, y),
            w,
          );
        }
        rock(c, 0, 96, 30, 16, col: const Color(0xFF8D7B62));
        rock(c, 70, 100, 34, 20, col: const Color(0xFF9C8A70));
        tree(
          c,
          14,
          50,
          36,
          canopy: const Color(0xFF7D9C4A),
          sway: math.sin(phase * 6.28),
        );
        tree(c, 88, 50, 30, canopy: const Color(0xFF8DA84F));
      default:
        sky(c);
    }
    _brush; // keep static field referenced
  }
}
