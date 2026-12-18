import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../engines/image_puzzle/jigsaw_geometry.dart';
import '../../engines/image_puzzle/puzzle_image.dart';
import '../../games/common/birds.dart';
import '../../shared/art/painted.dart';

const _pea = 'assets/puzzles/peacock.jpg';

// The six picture-puzzle cards (games 2-5 and 7; card 1 is in hub_art.dart)
// show the bird paintings the puzzles use.
const _pigeon = 'assets/puzzles/birds/green_pigeon.webp';
const _parakeet = 'assets/puzzles/birds/parakeet.webp';
const _owl = 'assets/puzzles/birds/eagle_owl.webp';
const _barbet = 'assets/puzzles/birds/barbet.webp';
const _dove = 'assets/puzzles/birds/spotted_dove.webp';
const _sandgrouse = 'assets/puzzles/birds/sandgrouse.webp';

/// The painting region each game face is built from. These are the artist's
/// full-resolution watercolours, so the faces stay sharp at any card size.
PaintedCrop faceCrop(int id) => switch (id) {
  2 => const PaintedCrop(_pigeon, .5, .5, 1.0),
  3 => const PaintedCrop(_parakeet, .5, .5, 1.0),
  4 => const PaintedCrop(_owl, .5, .5, 1.0),
  5 => const PaintedCrop(_barbet, .5, .5, 1.0),
  6 => const PaintedCrop(_owl, .5, .5, 1.0),
  7 => const PaintedCrop(_dove, .5, .5, 1.0),
  8 => const PaintedCrop(_sandgrouse, .5, .5, 1.0),
  9 => const PaintedCrop(_owl, .5, .7, .9),
  10 => const PaintedCrop(_pea, .5, .25, .9),
  11 => const PaintedCrop(_pigeon, .5, .5, 1.0),
  12 => const PaintedCrop(_pigeon, .5, .5, 1.0),
  13 => const PaintedCrop(_dove, .5, .5, 1.0),
  _ => const PaintedCrop('assets/forest/gir_card.webp', .5, .5, 1.0),
};

/// Hub card face for games 2-14: a watercolour card with the game's motif.
/// Shaped like [PaintedPoster] (cream mat, rounded) so every card matches.
class GameFace extends ConsumerWidget {
  const GameFace({
    super.key,
    required this.gameId,
    this.shadows = GirShadows.lifted,
  });
  final int gameId;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outer = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );
    final inner = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(23),
    );
    final Widget body = switch (gameId) {
      2 || 3 || 4 || 5 || 7 => _PaintedFace(gameId),
      _ => _ComposedFace(gameId),
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: outer,
        color: GirColors.ivory,
        shadows: shadows,
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: inner),
          child: SizedBox.expand(child: RepaintBoundary(child: body)),
        ),
      ),
    );
  }
}

// ------------------------------------------------ faces cut from the painting

class _PaintedFace extends ConsumerWidget {
  const _PaintedFace(this.id);
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = id == 7 ? const [_dove, _sandgrouse] : [faceCrop(id).asset];
    final loaded = [for (final a in assets) ref.watch(puzzleImageProvider(a))];
    if (loaded.any((l) => l.value == null)) {
      return const ColoredBox(color: GirColors.sandstone);
    }
    return CustomPaint(
      size: Size.infinite,
      painter: _MotifPainter(id, [for (final l in loaded) l.value!]),
    );
  }
}

/// Maps rectangles of the card onto the matching part of a painting crop.
class _Src {
  _Src(this.image, PaintedCrop crop, this.size)
    : src = crop.sourceFor(image, size.width / size.height);
  final ui.Image image;
  final Size size;
  final Rect src;

  Rect of(Rect r) => Rect.fromLTWH(
    src.left + r.left / size.width * src.width,
    src.top + r.top / size.height * src.height,
    r.width / size.width * src.width,
    r.height / size.height * src.height,
  );
}

final Paint _img = Paint()..filterQuality = FilterQuality.medium;
const _paper = Color(0xFFEFE0BC);
const _cream = Color(0xFFFFF8E9);

/// One piece of the painting, drawn with a soft shadow and cream edge.
void _tile(
  Canvas c,
  _Src s,
  Rect from,
  Rect dst, {
  double rot = 0,
  double radius = 6,
}) {
  c.save();
  if (rot != 0) {
    c.translate(dst.center.dx, dst.center.dy);
    c.rotate(rot);
    c.translate(-dst.center.dx, -dst.center.dy);
  }
  final rr = RRect.fromRectAndRadius(dst, Radius.circular(radius));
  c.drawRRect(
    rr.shift(const Offset(0, 2.5)),
    Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  c.save();
  c.clipRRect(rr);
  c.drawImageRect(s.image, s.of(from), dst, _img);
  c.restore();
  c.drawRRect(
    rr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = _cream,
  );
  c.restore();
}

void _marks(Canvas c, JigsawGeometry g, int rows, int cols) {
  final dark = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0x66203018);
  final light = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xCCFFF8E9);
  for (var r = 0; r < rows; r++) {
    for (var q = 0; q < cols; q++) {
      final p = g.piecePath(r, q);
      c.drawPath(p, dark);
      c.drawPath(p, light);
    }
  }
}

class _MotifPainter extends CustomPainter {
  _MotifPainter(this.id, this.imgs);
  final int id;
  final List<ui.Image> imgs;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _paper);
    switch (id) {
      case 2:
        _swap(canvas, size);
      case 3:
        _strips(canvas, size);
      case 4:
        _rotate(canvas, size);
      case 5:
        _missing(canvas, size);
      case 7:
        _double(canvas, size);
    }
  }

  // 2 · Tile Swap: a grid of tiles, two swapped, one gap.
  void _swap(Canvas c, Size size) {
    final s = _Src(imgs[0], faceCrop(2), size);
    const cols = 3, rows = 4;
    final area = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final cw = area.width / cols, ch = area.height / rows;
    Rect cell(int i) => Rect.fromLTWH(
      area.left + (i % cols) * cw,
      area.top + (i ~/ cols) * ch,
      cw,
      ch,
    );
    final perm = List<int>.generate(12, (i) => i);
    perm[1] = 6;
    perm[6] = 1;
    perm[5] = 8;
    perm[8] = 5;
    for (var i = 0; i < 12; i++) {
      final dst = cell(i).deflate(2.6);
      if (i == 11) {
        final rr = RRect.fromRectAndRadius(dst, const Radius.circular(6));
        c.drawRRect(rr, Paint()..color = const Color(0xFFE6D29D));
        c.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = _cream,
        );
      } else {
        _tile(c, s, cell(perm[i]), dst);
      }
    }
  }

  // 3 · Strip Puzzle: vertical strips out of order, two lifted.
  void _strips(Canvas c, Size size) {
    final s = _Src(imgs[0], faceCrop(3), size);
    const n = 5;
    final area = Rect.fromLTWH(8, 14, size.width - 16, size.height - 28);
    final cw = area.width / n;
    final perm = [2, 4, 1, 0, 3];
    for (var i = 0; i < n; i++) {
      final from = Rect.fromLTWH(
        area.left + perm[i] * cw,
        area.top,
        cw,
        area.height,
      );
      final lift = (i == 1 || i == 3) ? -12.0 : 0.0;
      final dst = Rect.fromLTWH(
        area.left + i * cw,
        area.top + lift,
        cw,
        area.height,
      ).deflate(2.6);
      _tile(c, s, from, dst, radius: 5);
    }
  }

  // 4 · Rotate & Arrange: tiles, some upside down.
  void _rotate(Canvas c, Size size) {
    final s = _Src(imgs[0], faceCrop(4), size);
    const cols = 2, rows = 3;
    final area = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final cw = area.width / cols, ch = area.height / rows;
    Rect cell(int i) => Rect.fromLTWH(
      area.left + (i % cols) * cw,
      area.top + (i ~/ cols) * ch,
      cw,
      ch,
    );
    const rots = [0.0, math.pi, math.pi, 0.0, 0.0, math.pi];
    for (var i = 0; i < 6; i++) {
      _tile(c, s, cell(i), cell(i).deflate(3), rot: rots[i], radius: 8);
    }
  }

  // 5 · Missing Pieces: holes in the painting, the pieces lying beside it.
  void _missing(Canvas c, Size size) {
    final s = _Src(imgs[0], faceCrop(5), size);
    final full = Offset.zero & size;
    c.drawImageRect(s.image, s.src, full, _img);
    final geo = JigsawGeometry(
      rows: 4,
      cols: 3,
      cellW: size.width / 3,
      cellH: size.height / 4,
      seed: 9,
    );
    const holes = [(1, 2), (2, 0), (3, 1)];
    for (final (r, q) in holes) {
      final p = geo.piecePath(r, q);
      c.drawPath(p, Paint()..color = const Color(0xFFEBDDB5));
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0x88403020),
      );
    }
    const spots = [(.80, .12, .22), (.22, .58, -.2), (.80, .86, .14)];
    for (var i = 0; i < holes.length; i++) {
      final (r, q) = holes[i];
      final p = geo.piecePath(r, q);
      final b = p.getBounds();
      final (fx, fy, rot) = spots[i];
      c.save();
      c.translate(size.width * fx, size.height * fy);
      c.rotate(rot);
      c.scale(.78);
      c.translate(-b.center.dx, -b.center.dy);
      c.drawPath(
        p.shift(const Offset(0, 5)),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      c.save();
      c.clipPath(p, doAntiAlias: true);
      c.drawImageRect(s.image, s.src, full, _img);
      c.restore();
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..color = _cream,
      );
      c.restore();
    }
  }

  // 7 · Double Trouble: two paintings, each with jigsaw cuts, overlapping.
  void _double(Canvas c, Size size) {
    final cs = Size(size.width * .70, size.height * .40);
    void card(ui.Image im, PaintedCrop crop, Offset ctr, double rot) {
      final m = _Src(im, crop, cs);
      c.save();
      c.translate(ctr.dx, ctr.dy);
      c.rotate(rot);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: cs.width,
        height: cs.height,
      );
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(10));
      c.drawRRect(
        rr.inflate(4).shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      c.drawRRect(rr.inflate(4), Paint()..color = _cream);
      c.save();
      c.clipRRect(rr);
      c.drawImageRect(im, m.src, rect, _img);
      c.translate(rect.left, rect.top);
      _marks(
        c,
        JigsawGeometry(
          rows: 2,
          cols: 3,
          cellW: cs.width / 3,
          cellH: cs.height / 2,
          seed: 5,
        ),
        2,
        3,
      );
      c.restore();
      c.restore();
    }

    card(
      imgs[0],
      const PaintedCrop(_dove, .5, .5, 1.0),
      Offset(size.width * .46, size.height * .29),
      -.09,
    );
    card(
      imgs[1],
      const PaintedCrop(_sandgrouse, .5, .5, 1.0),
      Offset(size.width * .54, size.height * .72),
      .07,
    );
  }

  @override
  bool shouldRepaint(_MotifPainter old) => old.id != id || old.imgs != imgs;
}

// ---------------------------------------- faces built from cut-outs on a wash

Widget _wash(PaintedCrop crop, {double blur = 0, double scrim = 0}) {
  Widget w = PaintedPoster(
    crop: crop,
    radius: 0,
    shadows: const [],
    frame: false,
  );
  if (blur > 0) {
    w = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(
        sigmaX: blur,
        sigmaY: blur,
        tileMode: TileMode.clamp,
      ),
      child: w,
    );
  }
  return Stack(
    fit: StackFit.expand,
    children: [
      w,
      if (scrim > 0) ColoredBox(color: Color.fromRGBO(20, 35, 22, scrim)),
    ],
  );
}

Widget _bird(String id, double w, {Color? color}) => SizedBox(
  width: w,
  height: w,
  child: birdPicture(id, color: color),
);

/// A bird cut-out with a cream sticker edge.
Widget _birdSticker(String id, double w) => Stack(
  alignment: Alignment.center,
  children: [
    Transform.scale(scale: 1.08, child: _bird(id, w, color: _cream)),
    _bird(id, w),
  ],
);

class _ComposedFace extends StatelessWidget {
  const _ComposedFace(this.id);
  final int id;

  @override
  Widget build(BuildContext context) {
    final crop = faceCrop(id);
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth, h = c.maxHeight;
        switch (id) {
          case 6: // Tangram: loose wooden pieces on a soft wash
            return Stack(
              fit: StackFit.expand,
              children: [
                _wash(crop, blur: 5, scrim: .1),
                CustomPaint(painter: _TangramPainter()),
              ],
            );
          case 8: // Shadow: animals above, their silhouettes below
            const ink = Color(0xFF3B2A1C);
            return Column(
              children: [
                Expanded(
                  flex: 11,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _wash(crop),
                      Align(
                        alignment: const Alignment(-.85, .85),
                        child: _bird('peafowl', w * .52),
                      ),
                      Align(
                        alignment: const Alignment(.92, .88),
                        child: _bird('spotted_owlet', w * .34),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 8,
                  child: ColoredBox(
                    color: _paper,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _bird('peafowl', w * .32, color: ink),
                        _bird('spotted_owlet', w * .26, color: ink),
                        _bird('pitta', w * .28, color: ink),
                      ],
                    ),
                  ),
                ),
              ],
            );
          case 9: // Footprints: a bird above, two pairs of feet on discs
            Widget disc(String bird) => Container(
              width: w * .38,
              height: w * .38,
              padding: EdgeInsets.all(w * .05),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _cream,
                border: Border.all(color: const Color(0x66614535), width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Image.asset('assets/legs/$bird.webp'),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                _wash(crop, blur: 5, scrim: .16),
                Align(
                  alignment: const Alignment(0, -.62),
                  child: _birdSticker('kingfisher', w * .7),
                ),
                Positioned(
                  left: w * .08,
                  bottom: h * .05,
                  child: disc('kingfisher'),
                ),
                Positioned(
                  right: w * .08,
                  bottom: h * .05,
                  child: disc('barbet'),
                ),
              ],
            );
          case 10: // Find My Home: three habitat windows
            Widget tile(String habitat, double left, double top, double rot) =>
                Positioned(
                  left: left,
                  top: top,
                  child: Transform.rotate(
                    angle: rot,
                    child: Container(
                      width: w * .68,
                      height: h * .24,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _cream,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 10,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/home/$habitat.webp',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                );
            return Stack(
              fit: StackFit.expand,
              children: [
                _wash(crop, blur: 6, scrim: .18),
                tile('banyan', w * .08, h * .07, -.07),
                tile('neem', w * .24, h * .38, .06),
                tile('palash', w * .1, h * .69, -.04),
              ],
            );
          case 11: // Build the Bird: a barbet cut into four loose parts
            final dw = w * .84, dh = dw;
            Widget part(int qx, int qy) {
              final dx = (qx == 0 ? -1 : 1) * w * .04;
              final dy = (qy == 0 ? -1 : 1) * w * .045;
              final rot = (qx == qy ? -.05 : .05);
              return Positioned(
                left: (w - dw) / 2,
                top: (h - dh) / 2,
                child: Transform.translate(
                  offset: Offset(dx, dy),
                  child: Transform.rotate(
                    angle: rot,
                    alignment: Alignment(
                      qx == 0 ? -.5 : .5,
                      qy == 0 ? -.5 : .5,
                    ),
                    child: ClipRect(
                      clipper: _Frac(
                        qx * .5,
                        qy * .5,
                        qx * .5 + .5,
                        qy * .5 + .5,
                      ),
                      child: SizedBox(
                        width: dw,
                        height: dh,
                        child: Image.asset(
                          birdAsset('barbet'),
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Colors.white),
                part(0, 0),
                part(1, 0),
                part(0, 1),
                part(1, 1),
              ],
            );
          case 12: // Feeding Time: birds on the left, their food on the right
            Widget at(String id, double left, double top, double size) =>
                Positioned(
                  left: w * left,
                  top: h * top,
                  width: w * size,
                  height: w * size,
                  child: Image.asset('assets/feeding/$id.webp'),
                );
            return Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Colors.white),
                CustomPaint(painter: _ArrowsPainter()),
                at('osprey', .04, .08, .44),
                at('sunbird', .05, .53, .40),
                at('fish', .59, .15, .34),
                at('flower', .60, .60, .32),
              ],
            );
          case 13: // Know My Name: animals beside blank name plates
            Widget row(String animal) => Expanded(
              child: Row(
                children: [
                  Expanded(child: Center(child: _birdSticker(animal, w * .34))),
                  Expanded(
                    child: Center(
                      child: Container(
                        width: w * .4,
                        height: h * .09,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFF7EBCB), Color(0xFFE6D29D)],
                          ),
                          border: Border.all(
                            color: const Color(0xFF8A6A47),
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x55000000),
                              blurRadius: 6,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Colors.white),
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: h * .04,
                    horizontal: w * .03,
                  ),
                  child: Column(
                    children: [row('barbet'), row('parakeet'), row('pitta')],
                  ),
                ),
              ],
            );
          default: // 14 · Build the Gir Forest: birds at home in the scene
            return _wash(crop);
        }
      },
    );
  }
}

class _Frac extends CustomClipper<Rect> {
  const _Frac(this.l, this.t, this.r, this.b);
  final double l, t, r, b;
  @override
  Rect getClip(Size s) =>
      Rect.fromLTRB(s.width * l, s.height * t, s.width * r, s.height * b);
  @override
  bool shouldReclip(_Frac old) => false;
}

/// Seven loose wooden tangram pieces.
class _TangramPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width * .2; // leg of a small triangle
    const s2 = 1.4142;
    // (points in units of u, centre as a fraction of the card, rotation)
    final pieces = <(List<Offset>, double, double, double)>[
      (const [Offset(0, 0), Offset(2, 0), Offset(0, 2)], .30, .26, .35),
      (const [Offset(0, 0), Offset(2, 0), Offset(0, 2)], .71, .30, -.6),
      (const [Offset(0, 0), Offset(s2, 0), Offset(0, s2)], .27, .58, 1.4),
      (const [Offset(0, 0), Offset(1, 0), Offset(0, 1)], .64, .54, .5),
      (const [Offset(0, 0), Offset(1, 0), Offset(0, 1)], .50, .68, -.9),
      (
        const [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)],
        .33,
        .83,
        .4,
      ),
      (
        const [
          Offset(0, 0),
          Offset(s2, 0),
          Offset(2.121, .707),
          Offset(.707, .707),
        ],
        .68,
        .82,
        -.3,
      ),
    ];
    const lights = [
      Color(0xFFE6B66E),
      Color(0xFFD9A257),
      Color(0xFFEBC27F),
      Color(0xFFD59A4E),
      Color(0xFFE2AE62),
      Color(0xFFEBC27F),
      Color(0xFFD9A257),
    ];
    for (var i = 0; i < pieces.length; i++) {
      final (pts, fx, fy, rot) = pieces[i];
      var cx = 0.0, cy = 0.0;
      for (final p in pts) {
        cx += p.dx;
        cy += p.dy;
      }
      cx /= pts.length;
      cy /= pts.length;
      final path = Path()..moveTo((pts[0].dx - cx) * u, (pts[0].dy - cy) * u);
      for (final p in pts.skip(1)) {
        path.lineTo((p.dx - cx) * u, (p.dy - cy) * u);
      }
      path.close();
      canvas.save();
      canvas.translate(size.width * fx, size.height * fy);
      canvas.rotate(rot);
      canvas.drawPath(
        path.shift(const Offset(0, 5)),
        Paint()
          ..color = const Color(0x77000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      final b = path.getBounds();
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(b.topLeft, b.bottomRight, [
            lights[i],
            Color.lerp(lights[i], const Color(0xFF8A5A2B), .45)!,
          ]),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2.4
          ..color = const Color(0xFF4A2F18),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TangramPainter old) => false;
}

/// Two dashed arrows from animals to their food.
class _ArrowsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = GirColors.earth;
    void arrow(Offset a, Offset b) {
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length - 12) {
          canvas.drawPath(m.extractPath(d, math.min(d + 9, m.length - 12)), p);
          d += 16;
        }
      }
      final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
      canvas.drawLine(b, b - Offset.fromDirection(ang - .5, 12), p);
      canvas.drawLine(b, b - Offset.fromDirection(ang + .5, 12), p);
    }

    arrow(
      Offset(size.width * .5, size.height * .25),
      Offset(size.width * .64, size.height * .24),
    );
    arrow(
      Offset(size.width * .43, size.height * .67),
      Offset(size.width * .62, size.height * .7),
    );
  }

  @override
  bool shouldRepaint(_ArrowsPainter old) => false;
}
