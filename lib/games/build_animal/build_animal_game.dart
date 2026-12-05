import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/difficulty.dart';
import '../../core/utilities/scale.dart';
import '../../engines/object_placement/placement_engine.dart';
import '../../shared/art/animal_figure.dart';
import '../../shared/controllers/game_session.dart';
import '../../shared/widgets/drag_host.dart';
import '../../shared/widgets/surfaces.dart';
import '../../shared/widgets/tray.dart';
import '../game_def.dart';
import 'animal_cut.dart';

/// 11 · Build the Animal — the watercolour cut-out of a wildlife animal is
/// cut into pieces; drag them back onto its outline. The pieces are the
/// artist's painting itself, never redrawn, so the finished animal is the
/// same one seen in the other games. The animal's name is shown above.
class BuildAnimalGame extends ConsumerStatefulWidget {
  const BuildAnimalGame(this.args, {super.key});
  final GameArgs args;
  @override
  ConsumerState<BuildAnimalGame> createState() => _BuildAnimalGameState();
}

class _BuildAnimalGameState extends ConsumerState<BuildAnimalGame>
    with SingleTickerProviderStateMixin {
  late final String animalId;
  late final AnimationController cheer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  final tray = TrayController();
  final boardKey = GlobalKey();
  ui.Image? image;
  Rect art = Rect.zero; // box of the animal's visible pixels
  List<AnimalCut> pieces = const [];
  ObjectPlacementEngine? engine;
  String? dragging;
  bool done = false;

  static double _tolerance(Difficulty d) => switch (d) {
    Difficulty.beginner => .24,
    Difficulty.easy => .19,
    Difficulty.medium => .15,
    Difficulty.advanced => .12,
    Difficulty.expert => .1,
  };
  static double _outlineAlpha(Difficulty d) => switch (d) {
    Difficulty.beginner => .5,
    Difficulty.easy => .38,
    Difficulty.medium => .24,
    Difficulty.advanced => .12,
    Difficulty.expert => .05,
  };
  static int _pieceCount(Difficulty d) => switch (d) {
    Difficulty.beginner => 4,
    Difficulty.easy => 6,
    Difficulty.medium => 9,
    Difficulty.advanced => 12,
    Difficulty.expert => 16,
  };

  @override
  void initState() {
    super.initState();
    final all = [
      for (final a in widget.args.wildlife.animals)
        if (paintedAnimals.contains(a.id)) a.id,
    ];
    animalId = all[(widget.args.seed ~/ 7) % all.length];
    _load();
  }

  Future<void> _load() async {
    final data = await rootBundle.load('assets/art/animals/$animalId.png');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final img = (await codec.getNextFrame()).image;
    final bytes = (await img.toByteData())!;
    if (!mounted) return;
    final cut = cutAnimal(
      bytes,
      img.width,
      img.height,
      _pieceCount(widget.args.difficulty),
    );
    final box = cut.art;
    final list = cut.pieces;
    final tol = _tolerance(widget.args.difficulty);
    setState(() {
      image = img;
      art = box;
      pieces = list;
      engine = ObjectPlacementEngine(
        items: [for (final p in list) PlaceItem(p.id, p.id)],
        spots: [
          for (final p in list) PlaceSpot.circle(p.id, p.id, p.center, tol),
        ],
      );
    });
    ref.read(gameSessionProvider.notifier).setTotal(list.length);
  }

  @override
  void dispose() {
    cheer.dispose();
    super.dispose();
  }

  AnimalCut _piece(String id) => pieces.firstWhere((p) => p.id == id);

  @override
  Widget build(BuildContext context) {
    final eng = engine;
    final img = image;
    if (eng == null || img == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final locale = Localizations.localeOf(context);
    final name = widget.args.wildlife.animal(animalId).name.of(locale);
    final peeking = ref.watch(gameSessionProvider.select((s) => s.peeking));
    final outline = peeking ? .85 : _outlineAlpha(widget.args.difficulty);
    final placed = eng.placed.keys.toSet();
    return DragHost(
      child: LayoutBuilder(
        builder: (context, c) {
          final pad = context.s(8);
          final signH = context.s(52);
          final trayH = (c.maxHeight * .24).clamp(
            context.s(110),
            context.s(360),
          );
          final side = math.min(
            c.maxWidth - pad * 2,
            c.maxHeight - trayH - signH - pad * 4,
          );
          final k = side / math.max(art.width, art.height); // px per image px
          return Padding(
            padding: EdgeInsets.all(pad),
            child: Column(
              children: [
                // The animal's name, always on show.
                SizedBox(
                  height: signH,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: WoodSign(text: name, fontSize: 24, maxLines: 1),
                    ),
                  ),
                ),
                SizedBox(height: pad),
                Expanded(
                  child: Center(
                    child: ParchmentPanel(
                      padding: EdgeInsets.zero,
                      color: const Color(0xFFEFE0B8),
                      child: SizedBox.square(
                        key: boardKey,
                        dimension: side,
                        child: AnimatedBuilder(
                          animation: cheer,
                          builder: (context, _) => Transform.scale(
                            scale: 1 + .06 * math.sin(cheer.value * math.pi),
                            child: CustomPaint(
                              size: Size.square(side),
                              painter: _BoardPainter(
                                img,
                                art,
                                [
                                  for (final p in pieces)
                                    if (placed.contains(p.id)) p,
                                ],
                                silhouette: Color.lerp(
                                  const Color(0xFFEFE0B8),
                                  const Color(0xFF3C281C),
                                  outline,
                                )!,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: pad),
                SizedBox(
                  height: trayH,
                  child: TrayPanel(
                    child: eng.loose.isEmpty
                        ? const TrayDone()
                        : PagedTray(
                            items: [for (final i in eng.loose) i.id],
                            controller: tray,
                            rows: trayH > context.s(200) ? 2 : 1,
                            slotBuilder: (ctx, id, slot) =>
                                _slot(ctx, id as String, slot, k, side, img),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _partView(ui.Image img, AnimalCut p, double width, double height) =>
      CustomPaint(
        size: Size(width, height),
        painter: AnimalCutPainter(img, p.src),
      );

  Widget _slot(
    BuildContext context,
    String id,
    double slot,
    double k,
    double side,
    ui.Image img,
  ) {
    if (id == dragging) return const SizedBox.shrink();
    final p = _piece(id);
    final fit = math.min(slot * .8 / p.src.width, slot * .8 / p.src.height);
    return DragSource(
      enabled: dragging == null && !done,
      sessionBuilder: (ctx) => _session(ctx, id, k, side, img),
      child: Center(
        // A mid-tone chip behind the piece, so pale parts (white feathers,
        // light fur) stay visible on the light tray.
        child: Container(
          width: slot * .94,
          height: slot * .94,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF5F6F66),
            borderRadius: BorderRadius.circular(slot * .14),
          ),
          child: SizedBox(
            width: p.src.width * fit,
            height: p.src.height * fit,
            child: _partView(img, p, p.src.width * fit, p.src.height * fit),
          ),
        ),
      ),
    );
  }

  DragSession _session(
    BuildContext context,
    String id,
    double k,
    double side,
    ui.Image img,
  ) {
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    setState(() => dragging = id);
    final p = _piece(id);
    final size = Size(p.src.width * k, p.src.height * k);
    final eng = engine!;
    return DragSession(
      feedback: _partView(img, p, size.width, size.height),
      feedbackSize: size,
      onDrop: (global) {
        final box = boardKey.currentContext?.findRenderObject() as RenderBox?;
        final back = tray.centerOf(id);
        if (box == null) return DropOutcome(settleTo: back);
        final local = box.globalToLocal(global);
        final pt = Offset(local.dx / side, local.dy / side);
        final session = ref.read(gameSessionProvider.notifier);
        final spot = eng.tryPlace(id, pt);
        session.addMove();
        if (spot == null) {
          audio.play(Sfx.wrong);
          return DropOutcome(settleTo: back);
        }
        final target = box.localToGlobal(
          Offset(spot.center.dx * side, spot.center.dy * side),
        );
        return DropOutcome(
          settleTo: target,
          onSettled: () {
            audio.play(Sfx.snap);
            if (!mounted) return;
            setState(() {});
            session.setProgress(eng.progress);
            if (eng.isComplete) {
              done = true;
              cheer.forward();
              Future.delayed(const Duration(milliseconds: 800), () {
                if (mounted) session.complete();
              });
            }
          },
        );
      },
      onEnd: () {
        if (mounted) setState(() => dragging = null);
      },
    );
  }
}

final _smooth = Paint()..filterQuality = FilterQuality.medium;

/// The outline of the whole animal, with the placed pieces painted over it.
class _BoardPainter extends CustomPainter {
  _BoardPainter(this.img, this.art, this.placed, {required this.silhouette});
  final ui.Image img;
  final Rect art;
  final List<AnimalCut> placed;
  final Color silhouette;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / math.max(art.width, art.height);
    final origin = Offset(
      (size.width - art.width * k) / 2 - art.left * k,
      (size.height - art.height * k) / 2 - art.top * k,
    );
    Rect dst(Rect s) => Rect.fromLTWH(
      origin.dx + s.left * k,
      origin.dy + s.top * k,
      s.width * k,
      s.height * k,
    );
    final whole = Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );
    canvas.drawImageRect(
      img,
      whole,
      dst(whole),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = ColorFilter.mode(silhouette, BlendMode.srcIn),
    );
    for (final p in placed) {
      canvas.drawImageRect(img, p.src, dst(p.src).inflate(.5), _smooth);
    }
  }

  @override
  bool shouldRepaint(_BoardPainter o) => true;
}

class AnimalCutPainter extends CustomPainter {
  AnimalCutPainter(this.img, this.src);
  final ui.Image img;
  final Rect src;
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawImageRect(img, src, Offset.zero & size, _smooth);
  @override
  bool shouldRepaint(AnimalCutPainter o) => o.src != src || o.img != img;
}
