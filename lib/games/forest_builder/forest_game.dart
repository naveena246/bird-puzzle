import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/difficulty.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../engines/object_placement/placement_engine.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/controllers/game_session.dart';
import '../../shared/widgets/ambient.dart';
import '../../shared/widgets/drag_host.dart';
import '../../shared/widgets/board_tray.dart';
import '../../shared/widgets/tray.dart';
import '../common/birds.dart';
import '../game_def.dart';

enum _Zone { woods, meadow, river }

const _scene = 'assets/forest/gir_scene.webp';

const _zoneRect = {
  // Parts of the painted scene: the branches, nest and tree hollow; the rocks
  // and path on the left; the stream and lotus pool on the right.
  _Zone.woods: Rect.fromLTRB(0, 0, 1, .48),
  _Zone.meadow: Rect.fromLTRB(0, .50, .60, 1),
  _Zone.river: Rect.fromLTRB(.48, .62, 1, .96),
};

class _Obj {
  const _Obj(
    this.id,
    this.zone,
    this.center,
    this.size, {
    required this.feet,
    required this.shape,
  });
  final String id; // bird id
  final _Zone zone;
  final Offset center; // the perch, as fractions of the scene
  final double size; // picture width as a fraction of board width
  final Offset feet; // where the toes are, as fractions of the picture
  final double shape; // picture width / height

  /// Where the picture goes on a [bw] x [bh] board so the toes meet the perch.
  Rect rect(double bw, double bh) {
    final w = size * bw, h = w / shape;
    return Rect.fromLTWH(
      center.dx * bw - feet.dx * w,
      center.dy * bh - feet.dy * h,
      w,
      h,
    );
  }
}

// Authored in priority order: the first N are used at difficulty N. The perches
// are measured on the scene painting and the feet on each bird's picture.
const _pool = <_Obj>[
  _Obj(
    'peafowl',
    _Zone.meadow,
    Offset(0.372, 0.915),
    0.34,
    feet: Offset(0.18, 0.91),
    shape: 0.948,
  ),
  _Obj(
    'spotted_owlet',
    _Zone.woods,
    Offset(0.098, 0.426),
    0.12,
    feet: Offset(0.49, 0.95),
    shape: 0.562,
  ),
  _Obj(
    'parakeet',
    _Zone.woods,
    Offset(0.351, 0.345),
    0.19,
    feet: Offset(0.69, 0.57),
    shape: 0.863,
  ),
  _Obj(
    'shoveler',
    _Zone.river,
    Offset(0.813, 0.936),
    0.19,
    feet: Offset(0.47, 0.92),
    shape: 1.064,
  ),
  _Obj(
    'barbet',
    _Zone.woods,
    Offset(0.446, 0.167),
    0.16,
    feet: Offset(0.41, 0.92),
    shape: 0.991,
  ),
  _Obj(
    'serpent_eagle',
    _Zone.woods,
    Offset(0.733, 0.383),
    0.2,
    feet: Offset(0.33, 0.93),
    shape: 0.921,
  ),
  _Obj(
    'spotted_dove',
    _Zone.woods,
    Offset(0.813, 0.239),
    0.17,
    feet: Offset(0.36, 0.92),
    shape: 1.016,
  ),
  _Obj(
    'pitta',
    _Zone.meadow,
    Offset(0.247, 0.760),
    0.17,
    feet: Offset(0.42, 0.93),
    shape: 0.966,
  ),
  _Obj(
    'osprey',
    _Zone.river,
    Offset(0.733, 0.768),
    0.2,
    feet: Offset(0.33, 0.93),
    shape: 0.978,
  ),
  _Obj(
    'eagle_owl',
    _Zone.meadow,
    Offset(0.287, 0.577),
    0.19,
    feet: Offset(0.18, 0.93),
    shape: 0.900,
  ),
];

/// 14 · Build the Gir Forest — put each bird on its perch, ground or
/// water; the finished forest comes alive.
class ForestGame extends ConsumerStatefulWidget {
  const ForestGame(this.args, {super.key});
  final GameArgs args;
  @override
  ConsumerState<ForestGame> createState() => _ForestGameState();
}

class _ForestGameState extends ConsumerState<ForestGame>
    with SingleTickerProviderStateMixin {
  late final List<_Obj> objs;
  late final ObjectPlacementEngine engine;
  late final AnimationController life = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();
  final tray = TrayController();
  final boardKey = GlobalKey();
  String? dragging;
  List<_Zone> hint = const [];
  String? zoneNote;
  bool done = false;
  static const aspect = 941 / 1672; // the scene painting, uncropped

  _Obj byId(String id) => objs.firstWhere((o) => o.id == id);

  @override
  void initState() {
    super.initState();
    final n = DifficultyRules.forestObjects(widget.args.difficulty)
        .clamp(1, _pool.length);
    objs = _pool.take(n).toList();
    final spots = [
      for (final o in objs) PlaceSpot(o.id, o.id, o.center, _zoneRect[o.zone]!),
    ];
    final items = [for (final o in objs) PlaceItem(o.id, o.id)];
    final rnd = math.Random(widget.args.seed);
    engine = ObjectPlacementEngine(items: items..shuffle(rnd), spots: spots);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(gameSessionProvider.notifier).setTotal(engine.total);
      }
    });
  }

  @override
  void dispose() {
    life.dispose();
    super.dispose();
  }

  Widget _look(_Obj o) => Image.asset(
    birdAsset(o.id),
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );

  String _zoneName(AppLocalizations l, _Zone z) => switch (z) {
    _Zone.woods => l.habWoodland,
    _Zone.meadow => l.habGrassland,
    _Zone.river => l.habWater,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final peeking = ref.watch(gameSessionProvider.select((s) => s.peeking));
    return DragHost(
      child: LayoutBuilder(
        builder: (context, c) {
          final split = TraySplit.of(
            context,
            c,
            frac: .22,
            minH: 105,
            maxH: 340,
          );
          final availH = split.availH;
          var bw = split.availW, bh = bw / aspect;
          if (bh > availH) {
            bh = availH;
            bw = bh * aspect;
          }
          return BoardTray(
            split: split,
            board: Container(
              key: boardKey,
              width: bw,
              height: bh,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(context.s(14)),
                border: Border.all(
                  color: const Color(0xFF3A2A1E),
                  width: context.s(4),
                ),
                boxShadow: GirShadows.soft,
              ),
              clipBehavior: Clip.antiAlias,
              child: AnimatedBuilder(
                animation: life,
                builder: (context, _) {
                  final placed = [
                    for (final e in engine.placed.entries)
                      (byId(e.value), e.key),
                  ]..sort((a, b) => a.$1.center.dy.compareTo(b.$1.center.dy));
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // The painted Gir scene; the game never alters it.
                      Image.asset(
                        _scene,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                      ),
                      for (final z in hint) _zoneHint(context, z, bw, bh, l),
                      for (final (o, _) in placed) _placed(o, bw, bh),
                      if (done) const AmbientLife(leaves: 10, butterflies: 4),
                      if (peeking) _peek(context, bw, bh),
                      if (done)
                        Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            margin: EdgeInsets.only(top: context.s(10)),
                            padding: EdgeInsets.symmetric(
                              horizontal: context.s(16),
                              vertical: context.s(6),
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xDDFFF8E9),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              l.forestReady,
                              style: TextStyle(
                                fontSize: context.s(17),
                                fontWeight: FontWeight.w700,
                                color: GirColors.deepForest,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            tray: TrayPanel(
              child: engine.loose.isEmpty
                  ? const TrayDone()
                  : PagedTray(
                      items: [for (final i in engine.loose) i.id],
                      controller: tray,
                      vertical: split.side,
                      rows: split.rows(context, twoRowsFrom: 190),
                      slotBuilder: (ctx, id, slot) {
                        id as String;
                        if (id == dragging) {
                          return const SizedBox.shrink();
                        }
                        final o = byId(id);
                        return DragSource(
                          enabled: dragging == null && !done,
                          sessionBuilder: (ctx) => _session(ctx, o, bw, bh),
                          child: Center(
                            child: SizedBox.square(
                              dimension: slot * .94,
                              child: _look(o),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _zoneHint(
    BuildContext context,
    _Zone z,
    double bw,
    double bh,
    AppLocalizations l,
  ) {
    final r = _zoneRect[z]!;
    return Positioned(
      left: r.left * bw,
      top: r.top * bh,
      width: r.width * bw,
      height: r.height * bh,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0x33FFF3C4),
            border: Border.all(color: GirColors.gold, width: 3),
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: Container(
              margin: EdgeInsets.all(context.s(4)),
              padding: EdgeInsets.symmetric(
                horizontal: context.s(8),
                vertical: context.s(2),
              ),
              decoration: BoxDecoration(
                color: GirColors.gold,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                _zoneName(l, z),
                style: TextStyle(
                  fontSize: context.s(13),
                  fontWeight: FontWeight.w700,
                  color: GirColors.earthDark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Hint: faint markers where the loose objects belong.
  Widget _peek(BuildContext context, double bw, double bh) {
    return IgnorePointer(
      child: Stack(
        children: [
          for (final i in engine.loose)
            () {
              final o = byId(i.id);
              return Positioned.fromRect(
                rect: o.rect(bw, bh),
                child: Opacity(opacity: .55, child: _look(o)),
              );
            }(),
        ],
      ),
    );
  }

  Widget _placed(_Obj o, double bw, double bh) {
    return Positioned.fromRect(
      key: ValueKey(o.id),
      rect: o.rect(bw, bh),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .6, end: 1),
        duration: GirDurations.slow,
        curve: Curves.elasticOut,
        builder: (context, v, child) => Transform.scale(
          scale: v,
          alignment: FractionalOffset(o.feet.dx, o.feet.dy),
          child: child,
        ),
        child: _look(o),
      ),
    );
  }

  DragSession _session(BuildContext context, _Obj o, double bw, double bh) {
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    final size = o.rect(bw, bh).size;
    setState(() {
      dragging = o.id;
      hint = [o.zone];
    });
    return DragSession(
      feedback: _look(o),
      feedbackSize: size,
      onDrop: (global) {
        final box = boardKey.currentContext?.findRenderObject() as RenderBox?;
        final back = tray.centerOf(o.id);
        if (box == null) return DropOutcome(settleTo: back);
        final local = box.globalToLocal(global);
        final session = ref.read(gameSessionProvider.notifier);
        final spot = engine.tryPlace(
          o.id,
          Offset(local.dx / bw, local.dy / bh),
        );
        session.addMove();
        if (spot == null) {
          audio.play(Sfx.wrong);
          return DropOutcome(settleTo: back);
        }
        final target = box.localToGlobal(byId(spot.id).rect(bw, bh).center);
        return DropOutcome(
          settleTo: target,
          onSettled: () {
            audio.play(Sfx.snap);
            // The peafowl is the only one of these birds with a recording.
            if (o.id == 'peafowl') {
              final sound = widget.args.wildlife.animal(o.id).sound;
              if (sound != null) audio.playAnimal(sound);
            }
            if (!mounted) return;
            setState(() {});
            session.setProgress(engine.progress);
            if (engine.isComplete) {
              setState(() => done = true);
              Future.delayed(const Duration(milliseconds: 2000), () {
                if (mounted) session.complete();
              });
            }
          },
        );
      },
      onEnd: () {
        if (mounted) {
          setState(() {
            dragging = null;
            hint = const [];
          });
        }
      },
    );
  }
}
