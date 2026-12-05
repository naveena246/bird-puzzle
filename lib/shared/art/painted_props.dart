import 'package:material_ui/material_ui.dart';

import 'painted.dart';
import 'props_art.dart';

/// Watercolour footprints. Only the families that have painted artwork are
/// listed; [hasPainted] lets a game keep every round in one art style.
class FootprintFigure extends StatelessWidget {
  const FootprintFigure(this.animalId, {super.key});
  final String animalId;

  static String? _asset(String id) => switch (id) {
    'lion' => 'print_lion',
    'leopard' => 'print_leopard',
    'chital' || 'sambar' || 'nilgai' => 'print_deer',
    'hyena' || 'jackal' => 'print_hyena',
    _ => null,
  };

  static bool hasPainted(String animalId) => _asset(animalId) != null;

  @override
  Widget build(BuildContext context) {
    final a = _asset(animalId);
    if (a == null) {
      return CustomPaint(
        painter: FootprintPainter(animalId),
        size: Size.infinite,
      );
    }
    return Image.asset(
      'assets/art/props/$a.png',
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// Watercolour food items.
class FoodFigure extends StatelessWidget {
  const FoodFigure(this.foodId, {super.key});
  final String foodId;

  static String? _asset(String id) => switch (id) {
    'grass' => 'food_grass',
    'leaves' => 'food_leaves',
    'fruit' => 'food_fruit',
    'prey' => 'food_prey',
    'seeds' => 'food_seeds',
    'fish' => 'food_fish',
    'carrion' => 'food_carrion',
    'smallPrey' => 'food_smallPrey',
    _ => null,
  };

  /// Foods that have watercolour artwork.
  static const painted = {
    'grass',
    'leaves',
    'fruit',
    'prey',
    'seeds',
    'fish',
    'carrion',
    'smallPrey',
  };

  @override
  Widget build(BuildContext context) {
    final a = _asset(foodId);
    if (a == null) {
      return CustomPaint(painter: FoodPainter(foodId), size: Size.infinite);
    }
    return Image.asset(
      'assets/art/props/$a.png',
      fit: BoxFit.contain,
      cacheWidth: 360,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// A habitat shown as a window onto one of the bundled watercolour paintings.
/// Each window is a part of a painting with no animal in it, so the animals
/// that are dragged on top are the only ones there. The paintings themselves
/// are never changed, only cropped.
PaintedCrop habitatCrop(String habitat) => switch (habitat) {
  // Sunlit trees and leaves, top of the rusty-spotted cat painting.
  'woodland' => const PaintedCrop('assets/puzzles/rustycat.jpg', .3, .1, .4),
  // Dry grass and wildflowers, bottom-left of the mongoose painting.
  'grassland' => const PaintedCrop(
    'assets/puzzles/mongoose.jpg',
    .22,
    .87,
    .42,
  ),
  // Acacia trees and hills, top-left of the peacock painting.
  'scrub' => const PaintedCrop('assets/puzzles/peacock.jpg', .28, .13, .45),
  // Boulders and dry grass, bottom of the chinkara painting.
  'rocky' => const PaintedCrop('assets/puzzles/chinkara.jpg', .5, .83, .5),
  // The river winding between hills, middle of the serpent eagle painting.
  'water' => const PaintedCrop(
    'assets/puzzles/serpenteagle.jpg',
    .75,
    .52,
    .42,
  ),
  _ => const PaintedCrop('assets/puzzles/mongoose.jpg', .22, .87, .42),
};

class HabitatPicture extends StatelessWidget {
  const HabitatPicture(this.habitat, {super.key});
  final String habitat;

  @override
  Widget build(BuildContext context) => PaintedPoster(
    crop: habitatCrop(habitat),
    radius: 0,
    shadows: const [],
    frame: false,
  );
}
