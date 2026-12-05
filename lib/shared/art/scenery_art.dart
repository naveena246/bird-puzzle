import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'props_art.dart';

/// Tree / rock / bush illustrations used by Build the Gir Forest.
class TreePainter extends CustomPainter {
  TreePainter({
    this.acacia = false,
    this.phase = 0,
    this.canopy = const Color(0xFF8DA84F),
  });
  final bool acacia;
  final double phase;
  final Color canopy;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    HabitatArt.tree(
      canvas,
      50,
      98,
      96,
      canopy: canopy,
      sway: math.sin(phase * math.pi * 2),
      acacia: acacia,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(TreePainter o) =>
      o.phase != phase || o.acacia != acacia || o.canopy != canopy;
}

class RockPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    HabitatArt.rock(canvas, 4, 96, 92, 70);
    canvas.restore();
  }

  @override
  bool shouldRepaint(RockPainter o) => false;
}

class BushPainter extends CustomPainter {
  BushPainter({this.phase = 0});
  final double phase;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final sway = math.sin(phase * math.pi * 2) * 1.2;
    final dark = Paint()..color = const Color(0xFF6C8744);
    final mid = Paint()..color = const Color(0xFF8FAA52);
    final light = Paint()..color = const Color(0xFFB4C874);
    canvas.drawOval(Rect.fromLTWH(4, 38, 92, 58), dark);
    canvas.drawOval(Rect.fromLTWH(14 + sway, 22, 50, 52), mid);
    canvas.drawOval(Rect.fromLTWH(44 + sway, 28, 46, 48), mid);
    canvas.drawOval(Rect.fromLTWH(26 + sway, 12, 40, 38), light);
    final flower = Paint()..color = const Color(0xFFE8B653);
    for (final o in const [
      Offset(30, 40),
      Offset(60, 30),
      Offset(72, 54),
      Offset(44, 58),
    ]) {
      canvas.drawCircle(o + Offset(sway, 0), 3.2, flower);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BushPainter o) => o.phase != phase;
}
