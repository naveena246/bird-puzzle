import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/perf/perf.dart';

/// Falling leaves/petals and drifting butterflies. Purely decorative; disabled
/// during gameplay to avoid distraction.
class AmbientLife extends StatefulWidget {
  const AmbientLife({super.key, this.leaves = 9, this.butterflies = 3});
  final int leaves;
  final int butterflies;
  @override
  State<AmbientLife> createState() => _AmbientLifeState();
}

class _AmbientLifeState extends State<AmbientLife>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Light mode: a third of the leaves and no butterflies.
    final lite = PerfScope.liteOf(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AmbientPainter(
            _c,
            lite ? (widget.leaves / 3).ceil() : widget.leaves,
            lite ? 0 : widget.butterflies,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _AmbientPainter extends CustomPainter {
  _AmbientPainter(this.anim, this.leaves, this.butterflies)
    : super(repaint: anim);
  final Animation<double> anim;
  final int leaves, butterflies;

  static const _leafColors = [
    Color(0xFFE8B653),
    Color(0xFFBE7048),
    Color(0xFF809B57),
    Color(0xFFD9892F),
    Color(0xFFE9742C),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    for (var i = 0; i < leaves; i++) {
      final speed = 1 + (i % 3);
      final p = ((t * speed + i / leaves) % 1.0);
      final x =
          size.width * ((i * 0.137 + 0.08) % 1.0) +
          math.sin(p * 6.28 * 2 + i) * size.width * .05;
      final y = -20 + p * (size.height + 40);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p * 6.28 * 2 + i);
      final c = _leafColors[i % _leafColors.length].withValues(alpha: .8);
      final s = size.width / 390 * (7 + (i % 3) * 2);
      if (i % 4 == 3) {
        // petal
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: s * 1.1, height: s * 1.8),
          Paint()..color = const Color(0xFFF2A07B).withValues(alpha: .8),
        );
      } else {
        final leaf = Path()
          ..moveTo(0, -s)
          ..quadraticBezierTo(s, -s * .2, 0, s)
          ..quadraticBezierTo(-s, -s * .2, 0, -s);
        canvas.drawPath(leaf, Paint()..color = c);
        canvas.drawLine(
          Offset(0, -s),
          Offset(0, s),
          Paint()
            ..color = Colors.black26
            ..strokeWidth = .8,
        );
      }
      canvas.restore();
    }
    for (var i = 0; i < butterflies; i++) {
      final p = (t * 2 + i / butterflies) % 1.0;
      final cx =
          size.width * (0.2 + 0.6 * ((i * 0.37) % 1)) +
          math.sin(p * 6.28 * 2 + i * 2) * size.width * .18;
      final cy =
          size.height * (0.25 + 0.2 * i) +
          math.cos(p * 6.28 * 3 + i) * size.height * .04;
      final flap = (math.sin(t * 6.28 * 90 + i) * .5 + .5);
      final s = size.width / 390 * 9;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(math.sin(p * 6.28 * 2 + i) * .5);
      final wing = Paint()
        ..color = (i.isEven ? const Color(0xFFF4C542) : const Color(0xFFE9742C))
            .withValues(alpha: .9);
      for (final side in const [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(side * s * (.5 + .5 * flap), -s * .3),
            width: s * (1.2 + flap),
            height: s * 1.6,
          ),
          wing,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(side * s * (.4 + .4 * flap), s * .5),
            width: s * (.8 + flap * .6),
            height: s,
          ),
          wing,
        );
      }
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: s * .3, height: s * 1.6),
        Paint()..color = const Color(0xFF3E2B20),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_AmbientPainter old) => false;
}
