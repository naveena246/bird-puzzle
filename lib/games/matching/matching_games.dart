import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/difficulty.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../data/models/wildlife.dart';
import '../../engines/matching/match_board.dart';
import '../../engines/matching/matching_engine.dart';
import '../../shared/widgets/surfaces.dart';
import '../common/birds.dart';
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

// ------------------------------------------------------------ 08 Shadow

MatchSetup shadowSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final n = DifficultyRules.matchItems(a.difficulty);
  final d = DifficultyRules.matchDistractors(a.difficulty);
  final looks = <String>{};
  final chosen = _pick(
    birds,
    birds.length,
    rnd,
  ).where((b) => looks.add(b.look)).take(n + d).toList();
  final active = chosen.take(n).map((x) => x.id).toList();
  final targets = [for (final c in chosen) c.id]..shuffle(rnd);
  return MatchSetup(
    engine: MatchingEngine(
      draggables: active,
      targets: targets,
      accepts: (x, y) => x == y,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => birdPicture(id),
    targetLook: (ctx, id, w, h, placed) {
      final found = placed.isNotEmpty;
      return ParchmentPanel(
        color: found ? const Color(0xFFEAF2D2) : null,
        padding: EdgeInsets.all(ctx.s(6)),
        child: Column(
          children: [
            Expanded(child: birdPicture(id, color: found ? null : _ink)),
            if (found)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  birdById(id).name.of(Localizations.localeOf(ctx)),
                  style: TextStyle(
                    fontSize: ctx.s(15),
                    fontWeight: FontWeight.w700,
                    color: GirColors.earth,
                  ),
                ),
              ),
          ],
        ),
      );
    },
    targetCols: targets.length > 4 ? 3 : 2,
  );
}

// ---------------------------------------------------------- 09 Footprints

/// The birds that have both a painting and a picture of their feet.
const legBirds = [
  'barbet',
  'spotted_owlet',
  'peafowl',
  'eagle_owl',
  'kingfisher',
];

/// Extra birds to choose from whose feet look like none of [legBirds].
const _legDecoys = [
  'green_pigeon',
  'parakeet',
  'shoveler',
  'gadwall',
  'serpent_eagle',
  'osprey',
];

MatchSetup footprintSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final n = math.min(DifficultyRules.matchItems(a.difficulty), legBirds.length);
  final owners = _pick(legBirds, n, rnd);
  final decoys = _pick(
    _legDecoys,
    DifficultyRules.matchDistractors(a.difficulty),
    rnd,
  );
  final targets = [...owners, ...decoys]..shuffle(rnd);
  return MatchSetup(
    engine: MatchingEngine(
      draggables: owners,
      targets: targets,
      accepts: (x, y) => x == y,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFF8E9),
        border: Border.all(
          color: GirColors.earth.withValues(alpha: .5),
          width: 2,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(s * .12),
        child: Image.asset(
          'assets/legs/$id.webp',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
    targetLook: (ctx, id, w, h, placed) => ParchmentPanel(
      color: placed.isNotEmpty ? const Color(0xFFEAF2D2) : null,
      padding: EdgeInsets.all(ctx.s(6)),
      child: Column(
        children: [
          Expanded(child: birdPicture(id)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _twoLines(birdById(id).name.of(Localizations.localeOf(ctx))),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ctx.s(14),
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: GirColors.earth,
              ),
            ),
          ),
        ],
      ),
    ),
    targetCols: targets.length > 4 ? 3 : 2,
    message: (ctx, legs, bird) =>
        birdById(bird).name.of(Localizations.localeOf(ctx)),
  );
}

// -------------------------------------------------------------- 10 Home

/// Where a bird sits on its habitat painting, as fractions of the square: the
/// point its toes rest on, and the width of its picture.
typedef HomeSpot = ({String bird, double x, double y, double size});

/// The habitats of Find My Home and the birds that live in each.
/// Gujarati and Hindi names NEED REVIEW by a native speaker.
const birdHomes = <({String id, L10nText name, List<HomeSpot> birds})>[
  (
    id: 'neem',
    name: L10nText('Neem Tree Hollow', 'લીમડાની બખોલ', 'नीम का कोटर'),
    birds: [
      (bird: 'spotted_owlet', x: 0.43, y: 0.66, size: 0.22),
      (bird: 'parakeet', x: 0.71, y: 0.68, size: 0.34),
    ],
  ),
  (
    id: 'forest',
    name: L10nText('Monsoon Forest', 'ચોમાસાનું જંગલ', 'मानसून का जंगल'),
    birds: [(bird: 'peafowl', x: 0.34, y: 0.86, size: 0.6)],
  ),
  (
    id: 'palash',
    name: L10nText('Palash Tree Nest', 'ખાખરાનો માળો', 'पलाश का घोंसला'),
    birds: [(bird: 'spotted_dove', x: 0.47, y: 0.62, size: 0.42)],
  ),
  (
    id: 'stream',
    name: L10nText('Forest Stream', 'જંગલનું ઝરણું', 'जंगल की धारा'),
    birds: [(bird: 'kingfisher', x: 0.47, y: 0.59, size: 0.34)],
  ),
  (
    id: 'banyan',
    name: L10nText('Banyan Fig Branch', 'વડની ડાળ', 'बरगद की डाल'),
    birds: [
      (bird: 'barbet', x: 0.37, y: 0.362, size: 0.28),
      (bird: 'green_pigeon', x: 0.7, y: 0.35, size: 0.34),
    ],
  ),
  (
    id: 'cliff',
    name: L10nText('Moonlit Cliff', 'ચાંદની રાતની ભેખડ', 'चाँदनी में चट्टान'),
    birds: [(bird: 'eagle_owl', x: 0.4, y: 0.545, size: 0.36)],
  ),
];

/// Where each resident's toes are in its picture (as fractions), and the
/// picture's width / height, so that it stands on its perch and never floats.
const _perching = <String, ({double fx, double fy, double shape})>{
  'spotted_owlet': (fx: 0.49, fy: 0.95, shape: 0.562),
  'parakeet': (fx: 0.69, fy: 0.57, shape: 0.863),
  'peafowl': (fx: 0.18, fy: 0.91, shape: 0.948),
  'spotted_dove': (fx: 0.36, fy: 0.92, shape: 1.016),
  'kingfisher': (fx: 0.44, fy: 0.86, shape: 0.957),
  'barbet': (fx: 0.41, fy: 0.92, shape: 0.991),
  'green_pigeon': (fx: 0.61, fy: 0.94, shape: 1.189),
  'eagle_owl': (fx: 0.18, fy: 0.93, shape: 0.900),
};

Widget _homeBird(String id) => Image.asset(
  'assets/home/$id.webp',
  fit: BoxFit.contain,
  filterQuality: FilterQuality.medium,
);

MatchSetup homeSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final hc = switch (a.difficulty) {
    Difficulty.beginner || Difficulty.easy => 3,
    Difficulty.medium || Difficulty.advanced => 4,
    Difficulty.expert => 5,
  };
  final homes = _pick(birdHomes, hc, rnd);
  // One resident from every habitat first, so none is left empty; second
  // residents then fill the round up to its size.
  final residents = [for (final h in homes) List.of(h.birds)..shuffle(rnd)];
  final birds = <String>[
    for (final r in residents) r.first.bird,
    ...([for (final r in residents) ...r.skip(1).map((s) => s.bird)]
          ..shuffle(rnd))
        .take(math.max(0, DifficultyRules.matchItems(a.difficulty) - hc)),
  ];
  final homeOf = {
    for (final h in birdHomes)
      for (final s in h.birds) s.bird: h.id,
  };
  return MatchSetup(
    engine: MatchingEngine(
      draggables: birds,
      targets: [for (final h in homes) h.id],
      accepts: (bird, home) => homeOf[bird] == home,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => _homeBird(id),
    targetLook: (ctx, id, w, h, placed) {
      final home = birdHomes.firstWhere((x) => x.id == id);
      final side = math.min(w, h);
      return Center(
        child: SizedBox.square(
          dimension: side,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ctx.s(GirRadii.md)),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/home/$id.webp',
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                for (final s in home.birds)
                  if (placed.contains(s.bird))
                    () {
                      final p = _perching[s.bird]!;
                      final bw = s.size * side, bh = bw / p.shape;
                      return Positioned(
                        left: s.x * side - p.fx * bw,
                        top: s.y * side - p.fy * bh,
                        width: bw,
                        height: bh,
                        child: _homeBird(s.bird),
                      );
                    }(),
                Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    margin: EdgeInsets.all(ctx.s(6)),
                    padding: EdgeInsets.symmetric(
                      horizontal: ctx.s(10),
                      vertical: ctx.s(3),
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE6FFF8E9),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        home.name.of(Localizations.localeOf(ctx)),
                        style: TextStyle(
                          fontSize: ctx.s(14),
                          fontWeight: FontWeight.w700,
                          color: GirColors.earth,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
    targetAspect: 1.0,
  );
}

// ---------------------------------------------------------- 12 Feeding

/// The birds of Feeding Time, each with the one food it is paired with.
/// Gujarati and Hindi names NEED REVIEW by a native speaker.
const feedingBirds = [
  (
    id: 'serpent_eagle',
    food: 'snake',
    name: L10nText(
      'Crested Serpent Eagle',
      'ચોટલીયો સાપમાર',
      'कलगीदार सर्प चील',
    ),
  ),
  (id: 'osprey', food: 'fish', name: L10nText('Osprey', 'માછીમાર', 'मछलीमार')),
  (
    id: 'eagle_owl',
    food: 'rat',
    name: L10nText('Indian Eagle-Owl', 'ઘુવડ', 'घुग्घू'),
  ),
  (
    id: 'sunbird',
    food: 'flower',
    name: L10nText('Purple Sunbird', 'શક્કરખોરો', 'शकरखोरा'),
  ),
  (
    id: 'green_pigeon',
    food: 'figs',
    name: L10nText('Green Pigeon', 'હરિયાળ', 'हरियल'),
  ),
];

/// Picture of a feeding-game bird or food.
Widget feedingPicture(String id) => Image.asset(
  'assets/feeding/$id.webp',
  fit: BoxFit.contain,
  filterQuality: FilterQuality.medium,
);

MatchSetup feedingSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final count = switch (a.difficulty) {
    Difficulty.beginner => 3,
    Difficulty.easy || Difficulty.medium => 4,
    _ => 5,
  };
  final all = List.of(feedingBirds)..shuffle(rnd);
  final birds = all.take(count).toList();
  final feed = {for (final b in birds) b.food: b.id};
  // Wrong foods belong to birds that are not in this round.
  final decoys = all
      .skip(count)
      .take(DifficultyRules.matchDistractors(a.difficulty))
      .map((b) => b.food);
  return MatchSetup(
    engine: MatchingEngine(
      draggables: [...feed.keys, ...decoys],
      required: feed.keys.toSet(),
      targets: [for (final b in birds) b.id],
      accepts: (food, bird) => feed[food] == bird,
      seed: a.seed,
    ),
    dragLook: (ctx, id, s) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFF8E9),
        border: Border.all(color: GirColors.leaf, width: 2.5),
      ),
      child: Padding(
        padding: EdgeInsets.all(s * .08),
        child: feedingPicture(id),
      ),
    ),
    targetLook: (ctx, id, w, h, placed) {
      final bird = feedingBirds.firstWhere((b) => b.id == id);
      return ParchmentPanel(
        padding: EdgeInsets.all(ctx.s(6)),
        child: Column(
          children: [
            Expanded(child: feedingPicture(id)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                bird.name.of(Localizations.localeOf(ctx)),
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
                    SizedBox.square(
                      dimension: ctx.s(28),
                      child: feedingPicture(f),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
    targetAspect: .82,
    targetCols: birds.length > 4 ? 3 : 2,
  );
}

// --------------------------------------------------------------- 13 Name

/// Breaks a long name at the space nearest its middle, never inside a word.
String _twoLines(String name) {
  if (name.length <= 10) return name;
  final spaces = [
    for (var i = 0; i < name.length; i++)
      if (name[i] == ' ') i,
  ];
  if (spaces.isEmpty) return name;
  final mid = name.length / 2;
  final at = spaces.reduce(
    (x, y) => (x - mid).abs() <= (y - mid).abs() ? x : y,
  );
  return '${name.substring(0, at)}\n${name.substring(at + 1)}';
}

/// One font size for every name chip of width [chip]: the largest at which the
/// longest bird name in this language still fits.
double _nameFontSize(TextStyle style, Locale locale, double chip) =>
    _nameSizes.putIfAbsent((
      style,
      locale,
      chip,
    ), () => _measureNames(style, locale, chip));

/// Measuring lays out every name, so each answer is kept.
final _nameSizes = <(TextStyle, Locale, double), double>{};

double _measureNames(TextStyle style, Locale locale, double chip) {
  var size = chip * .19;
  // Inside the chip's padding and border.
  final maxWidth = chip * .88 - 6, maxHeight = chip * .62 - 6;
  for (final b in birds) {
    final painter = TextPainter(
      text: TextSpan(
        text: _twoLines(b.name.of(locale)),
        style: style.copyWith(fontSize: 100),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    size = math.min(size, 100 * maxWidth / painter.width);
    size = math.min(size, 100 * maxHeight / painter.height);
    painter.dispose();
  }
  return size;
}

MatchSetup nameSetup(GameArgs a) {
  final rnd = math.Random(a.seed);
  final n = DifficultyRules.matchItems(a.difficulty);
  final d = DifficultyRules.matchDistractors(a.difficulty);
  final chosen = _pick(birds, n + d, rnd);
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
      final style = Theme.of(ctx).textTheme.bodyMedium!.merge(
        const TextStyle(
          height: 1.1,
          fontWeight: FontWeight.w700,
          color: GirColors.earthDark,
          // Spacing must scale with the size for the measurement to hold.
          letterSpacing: 0,
        ),
      );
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
          child: Text(
            _twoLines(birdById(id).name.of(locale)),
            textAlign: TextAlign.center,
            softWrap: false,
            textScaler: TextScaler.noScaling,
            style: style.copyWith(fontSize: _nameFontSize(style, locale, s)),
          ),
        ),
      );
    },
    targetLook: (ctx, id, w, h, placed) {
      final locale = Localizations.localeOf(ctx);
      final an = birdById(id);
      final ok = placed.isNotEmpty;
      return ParchmentPanel(
        color: ok ? const Color(0xFFEAF2D2) : null,
        padding: EdgeInsets.all(ctx.s(6)),
        child: Column(
          children: [
            Expanded(child: birdPicture(id)),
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
