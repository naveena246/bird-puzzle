import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/perf/perf.dart';
import '../../core/theme/tokens.dart';

/// The finish celebration: confetti that bursts from behind the "Well done"
/// popup and from the two bottom corners, then flutters down, and a gold
/// trophy that pops up at the top of the popup.

const _show = Duration(seconds: 11); // longer than the popup stays up

/// One piece of paper. Positions and speeds are in screen fractions, so the
/// same show fits any screen.
class _Piece {
  const _Piece({
    required this.start,
    required this.speed,
    required this.delay,
    required this.fall,
    required this.size,
    required this.color,
    required this.shape,
    required this.angle,
    required this.turn,
    required this.flip,
    required this.phase,
    required this.sway,
  });
  final Offset start, speed; // speed at launch, per second
  final double delay; // seconds
  final double fall; // steady falling speed once the air has slowed it
  final double size; // fraction of screen width
  final Color color;
  final int shape; // 0 square-cut paper, 1 thin strip, 2 dot
  final double angle, turn; // flat rotation and its rate
  final double flip; // tumbling rate (the paper turning over)
  final double phase, sway;
}

const _colors = [
  Color(0xFFFFC83D),
  Color(0xFFFF7A2F),
  Color(0xFFE8463C),
  Color(0xFFFF6FA5),
  Color(0xFF6DD47E),
  Color(0xFF45B7F0),
  Color(0xFF9B7BEA),
  Color(0xFFFFF4D6),
];

/// How quickly the air takes the launch speed out of a piece.
const _drag = 2.6;

List<_Piece> _makePieces({required bool front, required bool lite}) {
  final r = math.Random(front ? 91 : 17);
  double between(double a, double b) => a + (b - a) * r.nextDouble();
  _Piece piece(Offset start, Offset speed, double delay) => _Piece(
    start: start,
    speed: speed,
    delay: delay,
    fall: between(.10, .24),
    size: between(.016, .034) * (front ? 1.15 : 1),
    color: _colors[r.nextInt(_colors.length)],
    shape: r.nextInt(10) < 6 ? 0 : (r.nextBool() ? 1 : 2),
    angle: between(0, math.pi * 2),
    turn: between(-4, 4),
    flip: between(5, 13),
    phase: between(0, math.pi * 2),
    sway: between(.008, .035),
  );

  int n(int count) => lite ? (count * .75).round() : count;
  return [
    // The burst from behind the popup.
    if (!front)
      for (var i = 0; i < n(130); i++)
        piece(
          Offset(between(.40, .60), between(.40, .52)),
          Offset(between(-1.7, 1.7), between(-1.9, .35)),
          between(0, .18),
        ),
    // Two cannons in the bottom corners, aimed up and inwards, twice.
    for (final shot in [.15, 1.7])
      for (final side in [0.0, 1.0])
        for (var i = 0; i < n(front ? 22 : 18); i++)
          piece(
            Offset(side, 1.02),
            Offset(
              (side == 0 ? 1 : -1) * between(.15, 1.7),
              between(-2.9, -1.2),
            ),
            shot + between(0, .22),
          ),
    // A light shower from the top while the popup stays up.
    for (var i = 0; i < n(front ? 26 : 80); i++)
      piece(
        Offset(between(0, 1), -.05),
        Offset(between(-.15, .15), between(0, .2)),
        between(1.2, 8.5),
      ),
  ];
}

/// Fills the screen. Put one behind the popup and one ([front]) over it, so
/// the confetti has depth.
class CelebrationConfetti extends StatefulWidget {
  const CelebrationConfetti({super.key, this.front = false});
  final bool front;

  @override
  State<CelebrationConfetti> createState() => _CelebrationConfettiState();
}

class _CelebrationConfettiState extends State<CelebrationConfetti>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: _show)
    ..forward();
  List<_Piece>? _pieces;
  bool _lite = false;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A weak device gets fewer pieces, but they still move.
    final lite = PerfScope.liteOf(context);
    if (_pieces == null || lite != _lite) {
      _lite = lite;
      _pieces = _makePieces(front: widget.front, lite: lite);
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ConfettiPainter(_clock, _pieces!),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.clock, this.pieces) : super(repaint: clock);
  final Animation<double> clock;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock.value * _show.inMilliseconds / 1000;
    final paint = Paint();
    for (final p in pieces) {
      final t = now - p.delay;
      if (t <= 0) continue;
      // Launch speed fades into a steady, swaying fall.
      final slowed = (1 - math.exp(-_drag * t)) / _drag;
      final floating = 1 - math.exp(-t * 1.4);
      final x =
          p.start.dx +
          p.speed.dx * slowed +
          math.sin(p.phase + t * 3.1) * p.sway * floating;
      final y = p.start.dy + p.fall * t + (p.speed.dy - p.fall) * slowed;
      if (y > 1.06 || x < -.08 || x > 1.08) continue;

      final turned = math.cos(p.phase + p.flip * t); // 1 face on, 0 edge on
      final s = p.size * size.width;
      // The side facing away is in shadow; face on, it catches the light.
      paint.color = turned < 0
          ? Color.lerp(p.color, Colors.black, .30)!
          : Color.lerp(p.color, Colors.white, .30 * turned * turned)!;
      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(p.angle + p.turn * t);
      canvas.scale(1, turned.abs() < .08 ? .08 : turned.abs());
      switch (p.shape) {
        case 0:
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: s, height: s * .68),
            paint,
          );
        case 1:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: s * 1.5,
                height: s * .34,
              ),
              Radius.circular(s * .17),
            ),
            paint,
          );
        default:
          canvas.drawCircle(Offset.zero, s * .36, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.pieces != pieces;
}

const _intro = Duration(milliseconds: 1500);
const _wave = Duration(milliseconds: 3600);

/// Drives an entrance (0..1, once) and an endless gentle motion (0..1, looping).
class _Celebrating extends StatefulWidget {
  const _Celebrating(this.builder);
  final Widget Function(Animation<double> intro, Animation<double> wave)
  builder;

  @override
  State<_Celebrating> createState() => _CelebratingState();
}

class _CelebratingState extends State<_Celebrating>
    with TickerProviderStateMixin {
  late final _in = AnimationController(vsync: this, duration: _intro)
    ..forward();
  late final _loop = AnimationController(vsync: this, duration: _wave)
    ..repeat();

  @override
  void dispose() {
    _in.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: RepaintBoundary(child: widget.builder(_in, _loop)));
}

/// A gold cup that rises into place over slowly turning rays of light.
class CelebrationTrophy extends StatelessWidget {
  const CelebrationTrophy({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: _Celebrating(
      (intro, wave) => CustomPaint(
        painter: _TrophyPainter(intro, wave),
        size: Size.square(size),
      ),
    ),
  );
}

class _TrophyPainter extends CustomPainter {
  _TrophyPainter(this.intro, this.wave)
    : super(repaint: Listenable.merge([intro, wave]));
  final Animation<double> intro, wave;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final t = ((intro.value - .22) / .78).clamp(0.0, 1.0);
    final pop = Curves.elasticOut.transform(t);
    final w = wave.value * math.pi * 2;
    const c = Offset(50, 50);

    // Soft glow and rays.
    canvas.drawCircle(
      c,
      48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            GirColors.gold.withValues(alpha: .55 * t),
            GirColors.gold.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: 48)),
    );
    final ray = Paint()
      ..color = const Color(0xFFFFE9A8).withValues(alpha: .22 * t);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + w / 12;
      canvas.drawPath(
        Path()
          ..moveTo(50, 50)
          ..lineTo(50 + math.cos(a - .09) * 52, 50 + math.sin(a - .09) * 52)
          ..lineTo(50 + math.cos(a + .09) * 52, 50 + math.sin(a + .09) * 52)
          ..close(),
        ray,
      );
    }

    // The cup rises from below and settles.
    canvas.translate(50, 52 + (1 - Curves.easeOutCubic.transform(t)) * 40);
    canvas.scale(pop.clamp(0.0, 1.4));
    canvas.translate(-50, -52);

    const light = Color(0xFFFFEBA6), mid = Color(0xFFEDBB4A);
    const dark = Color(0xFFB77D1C);
    final gold = Paint()
      ..shader = const LinearGradient(
        colors: [dark, light, mid, dark],
        stops: [0, .34, .62, 1],
      ).createShader(const Rect.fromLTWH(24, 16, 52, 70));

    final handle = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = mid;
    canvas.drawPath(
      Path()
        ..moveTo(32, 27)
        ..cubicTo(15, 25, 17, 49, 38, 51),
      handle,
    );
    canvas.drawPath(
      Path()
        ..moveTo(68, 27)
        ..cubicTo(85, 25, 83, 49, 62, 51),
      handle,
    );

    // Bowl, stem and knot.
    canvas.drawPath(
      Path()
        ..moveTo(29, 20)
        ..lineTo(71, 20)
        ..cubicTo(71, 46, 63, 59, 50, 61)
        ..cubicTo(37, 59, 29, 46, 29, 20)
        ..close(),
      gold,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(26, 16, 74, 22, const Radius.circular(3)),
      gold,
    );
    canvas.drawRect(const Rect.fromLTRB(46, 59, 54, 71), gold);
    canvas.drawOval(const Rect.fromLTRB(43, 63, 57, 68), gold);

    // Plinth.
    canvas.drawRRect(
      RRect.fromLTRBR(38, 70, 62, 76, const Radius.circular(2.5)),
      gold,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(33, 75, 67, 87, const Radius.circular(3.5)),
      Paint()..color = GirColors.deepForest,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(42, 79, 58, 83, const Radius.circular(1.5)),
      gold,
    );

    // Star on the bowl.
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rad = i.isEven ? 10.0 : 4.4;
      final p = Offset(50 + math.cos(a) * rad, 37 + math.sin(a) * rad);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = const Color(0xFFFFFBEA));
    canvas.restore();

    // Twinkles around the cup.
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    const spots = [Offset(14, 22), Offset(86, 18), Offset(88, 66)];
    for (final (i, p) in spots.indexed) {
      final k = t * (.55 + .45 * math.sin(w * 2 + i * 2.1));
      if (k <= 0) continue;
      final s = 6.5 * k;
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - s)
          ..quadraticBezierTo(p.dx, p.dy, p.dx + s, p.dy)
          ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + s)
          ..quadraticBezierTo(p.dx, p.dy, p.dx - s, p.dy)
          ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - s),
        Paint()..color = const Color(0xFFFFF6D6),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrophyPainter old) => false;
}
