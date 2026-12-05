import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';

/// Draws a picture board split into a grid. Cells in [shown] display their
/// part of the picture; the rest are empty slots (dark holes when
/// [holeStyle], otherwise pale slots with an optional ghost of the picture).
class GridBoardPainter extends CustomPainter {
  GridBoardPainter({
    required this.src,
    required this.crop,
    required this.cols,
    required this.rows,
    required this.shown,
    this.holeStyle = false,
    this.ghost = 0,
    this.highlight,
  });
  final ui.Image src;
  final Rect crop;
  final int cols, rows;
  final Set<int> shown;
  final bool holeStyle;
  final double ghost;
  final int? highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / cols, ch = size.height / rows;
    final scw = crop.width / cols, sch = crop.height / rows;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF3A2A1E),
    );
    for (var i = 0; i < cols * rows; i++) {
      final c = i % cols, r = i ~/ cols;
      final dst = Rect.fromLTWH(c * cw, r * ch, cw, ch);
      final srcRect = Rect.fromLTWH(
        crop.left + c * scw,
        crop.top + r * sch,
        scw,
        sch,
      );
      final rr = RRect.fromRectAndRadius(
        dst.deflate(1),
        const Radius.circular(4),
      );
      if (shown.contains(i)) {
        canvas.save();
        canvas.clipRRect(rr);
        canvas.drawImageRect(
          src,
          srcRect,
          dst,
          Paint()..filterQuality = FilterQuality.medium,
        );
        canvas.restore();
      } else if (holeStyle) {
        canvas.drawRRect(rr, Paint()..color = const Color(0xFF241911));
        final border = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = i == highlight ? GirColors.gold : const Color(0xAAE8B653);
        canvas.drawRRect(rr.deflate(3), border);
      } else {
        canvas.drawRRect(rr, Paint()..color = const Color(0xFFD9C79F));
        if (ghost > 0) {
          canvas.save();
          canvas.clipRRect(rr);
          canvas.drawImageRect(
            src,
            srcRect,
            dst,
            Paint()
              ..filterQuality = FilterQuality.low
              ..color = Colors.white.withValues(alpha: ghost),
          );
          canvas.restore();
        }
        canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = i == highlight ? GirColors.gold : const Color(0x88614535),
        );
      }
    }
  }

  @override
  bool shouldRepaint(GridBoardPainter o) => true;
}
