import 'package:material_ui/material_ui.dart';

import 'animal_art.dart';
import 'part.dart';

/// Renders an animal (or one of its parts) from [AnimalArt].
class AnimalPainter extends CustomPainter {
  AnimalPainter(
    this.animalId, {
    this.silhouette,
    this.onlyPart,
    this.viewport,
    this.skipParts = const {},
  });

  final String animalId;
  final Color? silhouette;
  final String? onlyPart;
  final Rect? viewport; // art-space rect to fit; defaults to the whole animal
  final Set<String> skipParts;

  @override
  void paint(Canvas canvas, Size size) {
    final vp = viewport ?? AnimalArt.boundsOf(animalId).inflate(3);
    final scale =
        (size.width / vp.width).clamp(0.0, double.infinity) <
            size.height / vp.height
        ? size.width / vp.width
        : size.height / vp.height;
    final dx = (size.width - vp.width * scale) / 2 - vp.left * scale;
    final dy = (size.height - vp.height * scale) / 2 - vp.top * scale;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);
    final brush = Brush(canvas, silhouette: silhouette);
    for (final Part p in AnimalArt.parts(animalId)) {
      if (onlyPart != null && p.id != onlyPart) continue;
      if (skipParts.contains(p.id)) continue;
      brush.paintPart(p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(AnimalPainter old) =>
      old.animalId != animalId ||
      old.silhouette != silhouette ||
      old.onlyPart != onlyPart ||
      old.viewport != viewport ||
      old.skipParts != skipParts;
}

/// Animals that have painted watercolour cut-outs under assets/art/animals.
const paintedAnimals = {
  'lion',
  'leopard',
  'chital',
  'sambar',
  'nilgai',
  'hyena',
  'jackal',
  'langur',
  'mugger',
  'peafowl',
};

/// The illustrated character, same artwork in every game. Uses the painted
/// cut-out when there is one (a [silhouette] colour fills its outline), and
/// the code-drawn figure otherwise.
class AnimalFigure extends StatelessWidget {
  const AnimalFigure(this.animalId, {super.key, this.silhouette, this.size});
  final String animalId;
  final Color? silhouette;
  final double? size;

  @override
  Widget build(BuildContext context) {
    Widget w;
    if (paintedAnimals.contains(animalId)) {
      w = Padding(
        padding: const EdgeInsets.all(2),
        child: Image.asset(
          'assets/art/animals/$animalId.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        ),
      );
      if (silhouette != null) {
        w = ColorFiltered(
          colorFilter: ColorFilter.mode(silhouette!, BlendMode.srcIn),
          child: w,
        );
      }
    } else {
      w = RepaintBoundary(
        child: CustomPaint(
          painter: AnimalPainter(animalId, silhouette: silhouette),
          size: Size.square(size ?? 100),
        ),
      );
    }
    return size == null
        ? AspectRatio(aspectRatio: 1, child: w)
        : SizedBox.square(dimension: size, child: w);
  }
}
