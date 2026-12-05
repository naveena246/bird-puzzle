import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../engines/image_puzzle/puzzle_image.dart';

/// Paints one cell of [src] (cropped to the board aspect) into its box.
class TilePainter extends CustomPainter {
  TilePainter({
    required this.src,
    required this.crop,
    required this.cols,
    required this.rows,
    required this.col,
    required this.row,
    this.correct = false,
    this.hole = false,
  });
  final ui.Image src;
  final Rect crop;
  final int cols, rows, col, row;
  final bool correct, hole;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = crop.width / cols, ch = crop.height / rows;
    final s = Rect.fromLTWH(crop.left + col * cw, crop.top + row * ch, cw, ch);
    final dst = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(
      dst.deflate(1),
      const Radius.circular(4),
    );
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawImageRect(
      src,
      s,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = correct ? 3 : 1.2
        ..color = correct ? GirColors.gold : const Color(0x55FFFFFF),
    );
  }

  @override
  bool shouldRepaint(TilePainter o) =>
      o.src != src ||
      o.col != col ||
      o.row != row ||
      o.correct != correct ||
      o.cols != cols ||
      o.rows != rows;
}

class TileView extends StatelessWidget {
  const TileView({
    super.key,
    required this.src,
    required this.crop,
    required this.cols,
    required this.rows,
    required this.id,
    this.correct = false,
  });
  final ui.Image src;
  final Rect crop;
  final int cols, rows, id;
  final bool correct;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: TilePainter(
        src: src,
        crop: crop,
        cols: cols,
        rows: rows,
        col: id % cols,
        row: id ~/ cols,
        correct: correct,
      ),
      size: Size.infinite,
    ),
  );
}

/// Reference picture shown while the visitor holds the hint button.
class PeekOverlay extends StatelessWidget {
  const PeekOverlay({
    super.key,
    required this.src,
    required this.crop,
    required this.show,
  });
  final ui.Image src;
  final Rect crop;
  final bool show;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: show ? 1 : 0,
      duration: GirDurations.fast,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: RawImage(
          image: src,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  );
}

/// Loads a puzzle picture, then builds [builder] with it. Shared by all picture games.
class PictureLoader extends ConsumerWidget {
  const PictureLoader({super.key, required this.asset, required this.builder});
  final String asset;
  final Widget Function(BuildContext context, ui.Image image) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(puzzleImageProvider(asset));
    return a.when(
      data: (img) => builder(context, img),
      loading: () => const Center(
        child: SizedBox.square(
          dimension: 32,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: GirColors.gold,
          ),
        ),
      ),
      error: (e, _) => Center(child: Text('$e')),
    );
  }
}
