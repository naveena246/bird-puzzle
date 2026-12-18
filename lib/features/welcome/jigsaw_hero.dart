import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../engines/image_puzzle/jigsaw_geometry.dart';
import '../../engines/image_puzzle/puzzle_image.dart';

/// The watercolour painting as a jigsaw that loops forever: it rests whole,
/// breaks apart, drifts, then every piece flies home and it is whole again.
/// The painting itself is drawn untouched; only the pieces move.
class JigsawHero extends ConsumerStatefulWidget {
  const JigsawHero({
    super.key,
    this.asset = 'assets/puzzles/home_hero.webp',
    this.rows = 4,
    this.cols = 3,
    this.cycle = const Duration(seconds: 13),
  });
  final String asset;
  final int rows, cols;
  final Duration cycle;

  @override
  ConsumerState<JigsawHero> createState() => _JigsawHeroState();
}

class _JigsawHeroState extends ConsumerState<JigsawHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.cycle,
  )..repeat();
  _Rig? _rig;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  _Rig _rigFor(Size size) {
    final r = _rig;
    if (r != null && r.size == size) return r;
    return _rig = _Rig(size, widget.rows, widget.cols);
  }

  @override
  Widget build(BuildContext context) {
    final img = ref.watch(puzzleImageProvider(widget.asset));
    return LayoutBuilder(
      builder: (context, c) {
        return img.when(
          data: (image) {
            // The board takes the painting's own shape, so none of it is cut
            // off, and leaves a margin for pieces to fly into.
            final aspect = image.width / image.height;
            final w = math.min(c.maxWidth * .9, c.maxHeight * .9 * aspect);
            final size = Size(w, w / aspect);
            return Center(
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _JigsawPainter(_c, image, _rigFor(size)),
                    size: size,
                  ),
                ),
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        );
      },
    );
  }
}

/// Geometry and per-piece random targets, built once per board size.
class _Rig {
  _Rig(this.size, int rows, int cols)
    : geo = JigsawGeometry(
        rows: rows,
        cols: cols,
        cellW: size.width / cols,
        cellH: size.height / rows,
        seed: 11,
      ) {
    final rnd = math.Random(5);
    final bleedX = size.width * .04, bleedY = size.height * .07;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        paths.add(geo.piecePath(r, c));
        final ctr = geo.cellCenter(r, c);
        final tx =
            (ctr.dx +
                    (ctr.dx - size.width / 2) * .5 +
                    (rnd.nextDouble() - .5) * size.width * .5)
                .clamp(
                  geo.cellW * .45 - bleedX,
                  size.width - geo.cellW * .45 + bleedX,
                );
        final ty =
            (ctr.dy +
                    (ctr.dy - size.height / 2) * .45 +
                    (rnd.nextDouble() - .5) * size.height * .4)
                .clamp(
                  geo.cellH * .45 - bleedY,
                  size.height - geo.cellH * .45 + bleedY,
                );
        offsets.add(Offset(tx - ctr.dx, ty - ctr.dy));
        angles.add((rnd.nextDouble() - .5) * 1.3);
        leave.add(rnd.nextDouble());
        home.add(rnd.nextDouble());
      }
    }
  }
  final Size size;
  final JigsawGeometry geo;
  final paths = <Path>[];
  final offsets = <Offset>[];
  final angles = <double>[];
  final leave = <double>[]; // stagger when breaking apart
  final home = <double>[]; // stagger when returning
}

class _JigsawPainter extends CustomPainter {
  _JigsawPainter(this.anim, this.image, this.rig) : super(repaint: anim);
  final Animation<double> anim;
  final ui.Image image;
  final _Rig rig;

  // Cycle: rest -> break apart -> drift -> fly home -> rest.
  static const breakAt = .20, _breakLen = .14, _breakStagger = .06;
  static const homeAt = .54, _homeLen = .20, _homeStagger = .10;

  /// 0 = in place, 1 = fully scattered.
  double _scatter(double t, int i) {
    if (t < homeAt) {
      final u = ((t - breakAt - rig.leave[i] * _breakStagger) / _breakLen)
          .clamp(0.0, 1.0);
      return Curves.easeInOutCubic.transform(u);
    }
    final u = ((t - homeAt - rig.home[i] * _homeStagger) / _homeLen).clamp(
      0.0,
      1.0,
    );
    return 1 - Curves.easeInOutCubic.transform(u);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final board = Offset.zero & rig.size;
    final src = coverCrop(image, board.width / board.height);
    final sx = src.width / board.width, sy = src.height / board.height;
    final fill = Paint()..filterQuality = FilterQuality.medium;
    final n = rig.paths.length;

    // Pieces that are further from home are drawn on top.
    final order = List<int>.generate(n, (i) => i)
      ..sort((a, b) => _scatter(t, a).compareTo(_scatter(t, b)));

    for (final i in order) {
      final s = _scatter(t, i);
      final path = rig.paths[i];
      final r = i ~/ rig.geo.cols, c = i % rig.geo.cols;
      final ctr = rig.geo.cellCenter(r, c);
      final drift = math.sin(t * math.pi * 2 * 4 + i * 1.7) * 5 * s;
      canvas.save();
      canvas.translate(
        ctr.dx + rig.offsets[i].dx * s,
        ctr.dy + rig.offsets[i].dy * s + drift,
      );
      canvas.rotate(rig.angles[i] * s);
      canvas.scale(1 - .05 * s);
      canvas.translate(-ctr.dx, -ctr.dy);
      if (s > .02) {
        canvas.drawShadow(path, const Color(0xFF000000), 10 * s, false);
      }
      final b = path.getBounds();
      canvas.save();
      canvas.clipPath(path, doAntiAlias: true);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(
          src.left + b.left * sx,
          src.top + b.top * sy,
          b.width * sx,
          b.height * sy,
        ),
        b,
        fill,
      );
      canvas.restore();
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 + 1.2 * s
          ..color = Color.fromRGBO(255, 248, 233, .22 + .55 * s),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_JigsawPainter old) =>
      old.image != image || old.rig != rig;
}
