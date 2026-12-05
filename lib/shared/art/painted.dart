import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../engines/image_puzzle/puzzle_image.dart';

/// A square crop of one of the bundled watercolour paintings.
/// [cx], [cy] are the crop centre as fractions of the image; [side] is the
/// crop width as a fraction of the image width.
class PaintedCrop {
  const PaintedCrop(this.asset, this.cx, this.cy, this.side);
  final String asset;
  final double cx, cy, side;

  /// The part of [image] this crop shows when drawn into a box of [aspect]
  /// (width / height).
  ui.Rect sourceFor(ui.Image image, double aspect) {
    final iw = image.width.toDouble(), ih = image.height.toDouble();
    var w = (side * iw).clamp(8.0, iw);
    var h = w / aspect;
    if (h > ih) {
      h = ih;
      w = h * aspect;
    }
    final left = (cx * iw - w / 2).clamp(0.0, iw - w);
    final top = (cy * ih - h / 2).clamp(0.0, ih - h);
    return ui.Rect.fromLTWH(left, top, w, h);
  }

  static const lion = PaintedCrop('assets/puzzles/lion.webp', .70, .53, .44);
  static const leopard = PaintedCrop(
    'assets/puzzles/leopard.jpg',
    .40,
    .31,
    .52,
  );
  static const peafowl = PaintedCrop(
    'assets/puzzles/peacock.jpg',
    .28,
    .55,
    .60,
  );
  static const chital = PaintedCrop(
    'assets/puzzles/peacock.jpg',
    .62,
    .62,
    .40,
  );
  static const langur = PaintedCrop('assets/puzzles/river.jpg', .86, .25, .32);
  static const mugger = PaintedCrop('assets/puzzles/river.jpg', .55, .76, .55);
  static const river = PaintedCrop('assets/puzzles/river.jpg', .50, .50, 1.0);
  static const forest = PaintedCrop('assets/puzzles/lion.webp', .45, .22, .90);

  /// Animal id -> crop, when a painting of that animal exists.
  static PaintedCrop? forAnimal(String id) => switch (id) {
    'lion' => lion,
    'leopard' => leopard,
    'peafowl' => peafowl,
    'chital' => chital,
    'langur' => langur,
    'mugger' => mugger,
    _ => null,
  };
}

/// Watercolour medallion: a rounded crop of a painting with a paper-cream rim.
/// [washed] fades and desaturates it (used for "coming soon" items).
class PaintedMedallion extends ConsumerWidget {
  const PaintedMedallion({
    super.key,
    required this.crop,
    this.size,
    this.circle = false,
    this.washed = false,
    this.radius = 22,
  });
  final PaintedCrop crop;
  final double? size;
  final bool circle;
  final bool washed;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final img = ref.watch(puzzleImageProvider(crop.asset));
    final shape = circle
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    Widget body = img.when(
      data: (i) => CustomPaint(painter: _CropPainter(i, crop)),
      loading: () => const ColoredBox(color: GirColors.sandstone),
      error: (_, _) => const ColoredBox(color: GirColors.sandstone),
    );
    if (washed) {
      body = Opacity(
        opacity: .62,
        child: ColorFiltered(colorFilter: _desaturate, child: body),
      );
    }
    final framed = DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        color: GirColors.ivory,
        shadows: GirShadows.soft,
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: shape),
          child: body,
        ),
      ),
    );
    return size == null
        ? AspectRatio(aspectRatio: 1, child: framed)
        : SizedBox(width: size, height: size, child: framed);
  }
}

const _desaturate = ColorFilter.matrix(<double>[
  .55, .35, .10, 0, 20, //
  .30, .60, .10, 0, 20,
  .30, .35, .35, 0, 20,
  0, 0, 0, 1, 0,
]);

class _CropPainter extends CustomPainter {
  _CropPainter(this.image, this.crop);
  final ui.Image image;
  final PaintedCrop crop;

  @override
  void paint(Canvas canvas, Size size) {
    final iw = image.width.toDouble(), ih = image.height.toDouble();
    final aspect = size.width / size.height;
    var w = (crop.side * iw).clamp(8.0, iw);
    var h = w / aspect;
    if (h > ih) {
      h = ih;
      w = h * aspect;
    }
    final left = (crop.cx * iw - w / 2).clamp(0.0, iw - w);
    final top = (crop.cy * ih - h / 2).clamp(0.0, ih - h);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(left, top, w, h),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.image != image || old.crop != crop;
}

/// Tall poster-style crop of a painting that fills its parent (any aspect).
class PaintedPoster extends ConsumerWidget {
  const PaintedPoster({
    super.key,
    required this.crop,
    this.washed = false,
    this.radius = 28,
    this.shadows = GirShadows.lifted,
    this.frame = true,
  });
  final PaintedCrop crop;
  final bool washed;
  final double radius;

  /// Outer drop shadow; pass `const []` when the poster sits inside a frame.
  final List<BoxShadow> shadows;

  /// Cream mat around the painting; false makes the painting fill the shape.
  final bool frame;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final img = ref.watch(puzzleImageProvider(crop.asset));
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    Widget body = img.when(
      data: (i) =>
          CustomPaint(painter: _CropPainter(i, crop), size: Size.infinite),
      loading: () => const ColoredBox(color: GirColors.sandstone),
      error: (_, _) => const ColoredBox(color: GirColors.sandstone),
    );
    if (washed) {
      body = Opacity(
        opacity: .62,
        child: ColorFiltered(colorFilter: _desaturate, child: body),
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        color: frame ? GirColors.ivory : null,
        shadows: shadows,
      ),
      child: Padding(
        padding: EdgeInsets.all(frame ? 5 : 0),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: shape),
          child: SizedBox.expand(child: body),
        ),
      ),
    );
  }
}
