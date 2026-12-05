import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/difficulty.dart';
import '../../core/utilities/scale.dart';
import '../../engines/image_puzzle/grid_engines.dart';
import '../../engines/image_puzzle/puzzle_image.dart';
import '../../shared/controllers/game_session.dart';
import '../../shared/widgets/drag_host.dart';
import '../../shared/widgets/tray.dart';
import '../common/grid_board.dart';
import '../common/tile_view.dart';
import '../game_def.dart';

/// 05 · Missing Pieces — holes in the picture; matching pieces (plus
/// look-alike distractors from another scene) wait in the tray.
class MissingGame extends ConsumerStatefulWidget {
  const MissingGame(this.args, {super.key});
  final GameArgs args;
  @override
  ConsumerState<MissingGame> createState() => _MissingGameState();
}

class _MissingGameState extends ConsumerState<MissingGame> {
  late final MissingEngine engine;
  late final int cols, rows;
  final tray = TrayController();
  final boardKey = GlobalKey();
  int? draggingId;
  bool done = false;
  late final String decoyAsset;

  @override
  void initState() {
    super.initState();
    final r = DifficultyRules.missing(widget.args.difficulty);
    cols = r.cols;
    rows = r.rows;
    engine = MissingEngine(
      cols: cols,
      rows: rows,
      missing: r.missing,
      distractors: r.distractors,
      seed: widget.args.seed,
    );
    final scenes = widget.args.wildlife.scenes;
    decoyAsset = scenes[(widget.args.sceneIndex + 1) % scenes.length].asset;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(gameSessionProvider.notifier).setTotal(engine.total);
      }
    });
  }

  Set<int> get _shown => {
    for (var i = 0; i < cols * rows; i++)
      if (!engine.holes.contains(i) || engine.filled.contains(i)) i,
  };

  @override
  Widget build(BuildContext context) {
    final peeking = ref.watch(gameSessionProvider.select((s) => s.peeking));
    final needsDecoy = widget.args.difficulty.index >= 1;
    return DragHost(
      child: PictureLoader(
        asset: widget.args.scene.asset,
        builder: (context, img) => needsDecoy
            ? PictureLoader(
                asset: decoyAsset,
                builder: (context, decoy) =>
                    _layout(context, img, decoy, peeking),
              )
            : _layout(context, img, img, peeking),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    ui.Image img,
    ui.Image decoy,
    bool peeking,
  ) {
    return LayoutBuilder(
      builder: (context, c) {
        final pad = context.s(8);
        final trayH = (c.maxHeight * .24).clamp(context.s(110), context.s(380));
        final aspect = cols / rows;
        var bw = c.maxWidth - pad * 2, bh = bw / aspect;
        final availH = c.maxHeight - trayH - pad * 3;
        if (bh > availH) {
          bh = availH;
          bw = bh * aspect;
        }
        final crop = coverCrop(img, aspect);
        final decoyCrop = coverCrop(decoy, aspect);
        final cw = bw / cols, ch = bh / rows;
        return Padding(
          padding: EdgeInsets.all(pad),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SizedBox(
                    key: boardKey,
                    width: bw,
                    height: bh,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CustomPaint(
                              painter: GridBoardPainter(
                                src: img,
                                crop: crop,
                                cols: cols,
                                rows: rows,
                                shown: done
                                    ? {for (var i = 0; i < cols * rows; i++) i}
                                    : _shown,
                                holeStyle: true,
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: PeekOverlay(
                            src: img,
                            crop: crop,
                            show: peeking,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: pad),
              SizedBox(
                height: trayH,
                child: TrayPanel(
                  child: PagedTray(
                    items: engine.loose,
                    controller: tray,
                    rows: trayH > context.s(200) ? 2 : 1,
                    slotBuilder: (ctx, id, slot) => _slot(
                      ctx,
                      id as int,
                      slot,
                      img,
                      crop,
                      decoy,
                      decoyCrop,
                      cw,
                      ch,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tile(
    int id,
    ui.Image img,
    Rect crop,
    ui.Image decoy,
    Rect decoyCrop,
  ) {
    if (engine.isDistractor(id)) {
      final cell = (id - cols * rows) * 3 % (cols * rows);
      return TileView(
        src: decoy,
        crop: decoyCrop,
        cols: cols,
        rows: rows,
        id: cell,
      );
    }
    return TileView(src: img, crop: crop, cols: cols, rows: rows, id: id);
  }

  Widget _slot(
    BuildContext context,
    int id,
    double slot,
    ui.Image img,
    Rect crop,
    ui.Image decoy,
    Rect decoyCrop,
    double cw,
    double ch,
  ) {
    if (id == draggingId) return const SizedBox.shrink();
    final k = (slot * .94) / (cw > ch ? cw : ch);
    return DragSource(
      enabled: draggingId == null && !done,
      sessionBuilder: (ctx) =>
          _session(ctx, id, img, crop, decoy, decoyCrop, cw, ch),
      child: Center(
        child: SizedBox(
          width: cw * k,
          height: ch * k,
          child: _tile(id, img, crop, decoy, decoyCrop),
        ),
      ),
    );
  }

  DragSession _session(
    BuildContext context,
    int id,
    ui.Image img,
    Rect crop,
    ui.Image decoy,
    Rect decoyCrop,
    double cw,
    double ch,
  ) {
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    setState(() => draggingId = id);
    return DragSession(
      feedback: _tile(id, img, crop, decoy, decoyCrop),
      feedbackSize: Size(cw, ch),
      onDrop: (global) {
        final box = boardKey.currentContext?.findRenderObject() as RenderBox?;
        final back = tray.centerOf(id);
        if (box == null) return DropOutcome(settleTo: back);
        final local = box.globalToLocal(global);
        final col = (local.dx / cw).floor(), row = (local.dy / ch).floor();
        if (col < 0 || col >= cols || row < 0 || row >= rows) {
          return DropOutcome(settleTo: back);
        }
        final cell = row * cols + col;
        final session = ref.read(gameSessionProvider.notifier);
        if (!engine.holes.contains(cell) || engine.filled.contains(cell)) {
          return DropOutcome(settleTo: back);
        }
        final ok = engine.tryPlace(id, cell);
        session.addMove();
        if (ok) {
          return DropOutcome(
            settleTo: box.localToGlobal(
              Offset((col + .5) * cw, (row + .5) * ch),
            ),
            onSettled: () {
              audio.play(Sfx.snap);
              if (!mounted) return;
              setState(() {});
              session.setProgress(engine.filled.length);
              if (engine.isComplete) {
                setState(() => done = true);
                Future.delayed(const Duration(milliseconds: 800), () {
                  if (mounted) session.complete();
                });
              }
            },
          );
        }
        audio.play(Sfx.wrong);
        return DropOutcome(settleTo: back);
      },
      onEnd: () {
        if (mounted) setState(() => draggingId = null);
      },
    );
  }
}
