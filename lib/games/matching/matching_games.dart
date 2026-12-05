import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/difficulty.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../data/models/wildlife.dart';
import '../../engines/matching/match_board.dart';
import '../../engines/matching/matching_engine.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/art/animal_figure.dart';
import '../../shared/art/painted_props.dart';
import '../../shared/widgets/surfaces.dart';
import '../game_def.dart';

/// Everything a matching game supplies to the shared [MatchBoard].
class MatchSetup {
  MatchSetup({
    required this.engine,
    required this.dragLook,
    required this.targetLook,
    this.targetCols = 2,
    this.targetAspect = 1,
    this.message,
    this.dragScale = .8,
  });
  final MatchingEngine engine;
  final DragLook dragLook;
  final TargetLook targetLook;
  final int targetCols;
  final double targetAspect, dragScale;
  final String? Function(BuildContext, String, String)? message;
}

typedef MatchFactory = MatchSetup Function(GameArgs args);

class MatchGame extends StatefulWidget {
  const MatchGame(this.args, {super.key, required this.factory});
  final GameArgs args;
  final MatchFactory factory;
  @override
  State<MatchGame> createState() => _MatchGameState();
}

class _MatchGameState extends State<MatchGame> {
  late final MatchSetup setup = widget.factory(widget.args);
  @override
  Widget build(BuildContext context) => MatchBoard(
    engine: setup.engine,
    dragLook: setup.dragLook,
    targetLook: setup.targetLook,
    targetCols: setup.targetCols,
    targetAspect: setup.targetAspect,
    message: setup.message,
    dragScale: setup.dragScale,
  );
}

// ---------------------------------------------------------------- helpers

List<T> _pick<T>(List<T> from, int n, math.Random rnd) =>
    (List.of(from)..shuffle(rnd)).take(n).toList();

const _ink = Color(0xFF2B2118);

Widget _animalTarget(
  BuildContext context,
  Animal a,
  double w,
  double h, {
  required bool silhouette,
  required bool revealed,
  bool label = true,
}) {
  final locale = Localizations.localeOf(context);
  final show = !silhouette || revealed;
  return ParchmentPanel(
    color: revealed ? const Color(0xFFEAF2D2) : null,
    padding: EdgeInsets.all(context.s(6)),
    child: Column(
      children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: GirDurations.slow,
            child: AnimalFigure(
              a.id,
              key: ValueKey(show),
              silhouette: show ? null : _ink,
            ),
          ),
        ),
        if (label && show)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              a.name.of(locale),
              style: TextStyle(
                fontSize: context.s(15),
                fontWeight: FontWeight.w700,
                color: GirColors.earth,
              ),
            ),
          ),
      ],
    ),
  );
}

// ------------------------------------------------------------ 08 Shadow

MatchSetup shadowSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final n = DifficultyRules.matchItems(a.difficulty);
  final d = DifficultyRules.matchDistractors(a.difficulty);
  final chosen = _pick(a.wildlife.animals, n + d, rnd);
  final active = chosen.take(n).map((x) => x.id).toList();
  final targets = [for (final c in chosen) c.id]..shuffle(rnd);
  return MatchSetup(
    engine: MatchingEngine(
      draggables: active,
      targets: targets,
      accepts: (x, y) => x == y,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => AnimalFigure(id),
    targetLook: (ctx, id, w, h, placed) => _animalTarget(
      ctx,
      a.wildlife.animal(id),
      w,
      h,
      silhouette: true,
      revealed: placed.isNotEmpty,
    ),
    targetCols: targets.length > 4 ? 3 : 2,
  );
}

// ---------------------------------------------------------- 09 Footprints

MatchSetup footprintSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final byKind = <String, List<Animal>>{};
  for (final an in a.wildlife.animals.where(
    (x) => FootprintFigure.hasPainted(x.id),
  )) {
    byKind.putIfAbsent(an.footprint.kind, () => []).add(an);
  }
  final kinds = byKind.keys.toList()..shuffle(rnd);
  final n = math.min(DifficultyRules.matchItems(a.difficulty), kinds.length);
  final makers = [
    for (final k in kinds.take(n)) byKind[k]![rnd.nextInt(byKind[k]!.length)],
  ];
  final others = a.wildlife.animals.where((x) => !makers.contains(x)).toList()
    ..shuffle(rnd);
  final decoys = others
      .take(DifficultyRules.matchDistractors(a.difficulty))
      .toList();
  final targets = [...makers, ...decoys].map((x) => x.id).toList()
    ..shuffle(rnd);
  return MatchSetup(
    engine: MatchingEngine(
      draggables: [for (final m in makers) m.id],
      targets: targets,
      // Any animal with the same kind of foot is a valid owner of the print.
      accepts: (print, animal) =>
          a.wildlife.animal(print).footprint.kind ==
          a.wildlife.animal(animal).footprint.kind,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFD9BF8C),
        border: Border.all(
          color: GirColors.earth.withValues(alpha: .5),
          width: 2,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(s * .16),
        child: FootprintFigure(id),
      ),
    ),
    targetLook: (ctx, id, w, h, placed) => _animalTarget(
      ctx,
      a.wildlife.animal(id),
      w,
      h,
      silhouette: false,
      revealed: placed.isNotEmpty,
    ),
    targetCols: targets.length > 4 ? 3 : 2,
    message: (ctx, print, animal) =>
        a.wildlife.animal(animal).footprint.tip.of(Localizations.localeOf(ctx)),
  );
}

// -------------------------------------------------------------- 10 Home

String _habitatLabel(AppLocalizations l, Habitat h) => switch (h) {
  Habitat.woodland => l.habWoodland,
  Habitat.grassland => l.habGrassland,
  Habitat.scrub => l.habScrub,
  Habitat.rocky => l.habRocky,
  Habitat.water => l.habWater,
};

/// Size of an animal that has reached its habitat tile.
double _homeSize(double w, double h, int count) =>
    math.min(h * .6, w * 1.1 / count);

MatchSetup homeSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final hc = switch (a.difficulty) {
    Difficulty.beginner || Difficulty.easy => 3,
    Difficulty.medium || Difficulty.advanced => 4,
    Difficulty.expert => 5,
  };
  final habitats = _pick(Habitat.values, hc, rnd);
  final eligible = a.wildlife.animals
      .where((x) => x.habitats.any(habitats.contains))
      .toList();
  final n = math.min(DifficultyRules.matchItems(a.difficulty), eligible.length);
  final animals = _pick(eligible, n, rnd);
  return MatchSetup(
    engine: MatchingEngine(
      draggables: [for (final x in animals) x.id],
      targets: [for (final h in habitats) h.name],
      accepts: (an, hab) =>
          a.wildlife.animal(an).habitats.contains(Habitat.values.byName(hab)),
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => AnimalFigure(id),
    targetLook: (ctx, id, w, h, placed) {
      final l = AppLocalizations.of(ctx);
      return ClipRRect(
        borderRadius: BorderRadius.circular(ctx.s(GirRadii.md)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            HabitatPicture(id),
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: EdgeInsets.only(top: ctx.s(6)),
                padding: EdgeInsets.symmetric(
                  horizontal: ctx.s(10),
                  vertical: ctx.s(3),
                ),
                decoration: BoxDecoration(
                  color: const Color(0xCCFFF8E9),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  _habitatLabel(l, Habitat.values.byName(id)),
                  style: TextStyle(
                    fontSize: ctx.s(14),
                    fontWeight: FontWeight.w700,
                    color: GirColors.earth,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.all(ctx.s(2)),
                // One row along the bottom; each animal is as big as the
                // tile allows, overlapping a little when there are many, so
                // it never shrinks to a speck once it is home.
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < placed.length; i++)
                      Transform.translate(
                        offset: Offset(
                          i == 0
                              ? 0
                              : -_homeSize(w, h, placed.length) * .12 * i,
                          0,
                        ),
                        child: SizedBox.square(
                          dimension: _homeSize(w, h, placed.length),
                          child: AnimalFigure(placed[i]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
    targetAspect: 1.0,
  );
}

// ---------------------------------------------------------- 12 Feeding

MatchSetup feedingSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final ac = switch (a.difficulty) {
    Difficulty.beginner => 3,
    Difficulty.easy || Difficulty.medium => 4,
    _ => 5,
  };
  // Every animal is fed ONE food: its staple, from the verified diet data
  // (docs/diet-sources.md). The animals of a round all have different staples,
  // so each food has exactly one right animal.
  final pool = [...a.wildlife.animals]..shuffle(rnd);
  final animals = <Animal>[];
  for (final x in pool) {
    if (animals.length == ac) break;
    if (animals.any((o) => o.mainFood == x.mainFood)) continue;
    animals.add(x);
  }
  final feed = <String, String>{for (final x in animals) x.mainFood: x.id};
  final chosen = feed.keys.toList();
  // Wrong foods: nothing any animal of this round really eats, so a "wrong"
  // food is never actually right for one of them.
  final eaten = <String>{for (final x in animals) ...x.diet};
  final decoyPool =
      a.wildlife.foods
          .map((f) => f.id)
          .where((f) => FoodFigure.painted.contains(f) && !eaten.contains(f))
          .toList()
        ..shuffle(rnd);
  final decoys = decoyPool
      .take(DifficultyRules.matchDistractors(a.difficulty))
      .toList();
  return MatchSetup(
    engine: MatchingEngine(
      draggables: [...chosen, ...decoys],
      required: chosen.toSet(),
      targets: [for (final x in animals) x.id],
      accepts: (food, an) => feed[food] == an,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFF8E9),
        border: Border.all(color: GirColors.leaf, width: 2.5),
      ),
      child: Padding(padding: EdgeInsets.all(s * .12), child: FoodFigure(id)),
    ),
    targetLook: (ctx, id, w, h, placed) {
      final an = a.wildlife.animal(id);
      final locale = Localizations.localeOf(ctx);
      return ParchmentPanel(
        padding: EdgeInsets.all(ctx.s(6)),
        child: Column(
          children: [
            Expanded(child: AnimalFigure(id)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                an.name.of(locale),
                style: TextStyle(
                  fontSize: ctx.s(15),
                  fontWeight: FontWeight.w700,
                  color: GirColors.earth,
                ),
              ),
            ),
            SizedBox(
              height: ctx.s(30),
              child: Wrap(
                spacing: 3,
                alignment: WrapAlignment.center,
                children: [
                  for (final f in placed)
                    SizedBox.square(dimension: ctx.s(28), child: FoodFigure(f)),
                ],
              ),
            ),
          ],
        ),
      );
    },
    targetAspect: .82,
    targetCols: animals.length > 4 ? 3 : 2,
  );
}

// --------------------------------------------------------------- 13 Name

MatchSetup nameSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final n = DifficultyRules.matchItems(a.difficulty);
  final d = DifficultyRules.matchDistractors(a.difficulty);
  final chosen = _pick(a.wildlife.animals, n + d, rnd);
  final named = chosen.take(n).map((x) => x.id).toList();
  final targets = [for (final c in chosen) c.id]..shuffle(rnd);
  return MatchSetup(
    engine: MatchingEngine(
      draggables: named,
      targets: targets,
      accepts: (x, y) => x == y,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) {
      final locale = Localizations.localeOf(ctx);
      return Center(
        child: Container(
          width: s,
          height: s * .62,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: s * .06),
          decoration: BoxDecoration(
            color: GirColors.gold,
            borderRadius: BorderRadius.circular(s * .2),
            border: Border.all(color: Colors.white54, width: 2),
            boxShadow: GirShadows.soft,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              a.wildlife.animal(id).name.of(locale),
              style: TextStyle(
                fontSize: s * .26,
                fontWeight: FontWeight.w700,
                color: GirColors.earthDark,
              ),
            ),
          ),
        ),
      );
    },
    targetLook: (ctx, id, w, h, placed) {
      final locale = Localizations.localeOf(ctx);
      final an = a.wildlife.animal(id);
      final ok = placed.isNotEmpty;
      return ParchmentPanel(
        color: ok ? const Color(0xFFEAF2D2) : null,
        padding: EdgeInsets.all(ctx.s(6)),
        child: Column(
          children: [
            Expanded(child: AnimalFigure(id)),
            SizedBox(
              height: ctx.s(26),
              child: ok
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        an.name.of(locale),
                        style: TextStyle(
                          fontSize: ctx.s(16),
                          fontWeight: FontWeight.w700,
                          color: GirColors.deepForest,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      );
    },
    targetCols: targets.length > 4 ? 3 : 2,
    targetAspect: .95,
  );
}
