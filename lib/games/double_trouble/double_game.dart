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

/// 06 · Double Trouble — two pictures, one shared tray of mixed pieces.
class DoubleGame extends ConsumerStatefulWidget {
  const DoubleGame(this.args, {super.key});
  final GameArgs args;
  @override
  ConsumerState<DoubleGame> createState() => _DoubleGameState();
}

class _DoubleGameState extends ConsumerState<DoubleGame> {
  late final DoubleEngine engine;
  late final int cols, rows;
  final tray = TrayController();
  final boardKeys = [GlobalKey(), GlobalKey()];
  int? draggingId;
  bool done = false;

  @override
  void initState() {
    super.initState();
    final (c, r) = DifficultyRules.doubleGrid(widget.args.difficulty);
    cols = c;
    rows = r;
    engine = DoubleEngine(cols: c, rows: r, seed: widget.args.seed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(gameSessionProvider.notifier).setTotal(engine.total);
      }
    });
  }

  Set<int> _shown(int board) => {
    for (final id in engine.placed)
      if (engine.boardOf(id) == board) engine.cellOf(id),
  };

  @override
  Widget build(BuildContext context) {
    final scenes = widget.args.wildlife.scenes;
    final a = scenes[widget.args.sceneIndex % scenes.length].asset;
    final b = scenes[(widget.args.sceneIndex + 1) % scenes.length].asset;
    final peeking = ref.watch(gameSessionProvider.select((s) => s.peeking));
    final ghost = DifficultyRules.ghostPreview(widget.args.difficulty)
        ? .22
        : 0.0;
    return DragHost(
      child: PictureLoader(
        asset: a,
        builder: (context, imgA) => PictureLoader(
          asset: b,
          builder: (context, imgB) =>
              _layout(context, [imgA, imgB], peeking, ghost),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    List<ui.Image> imgs,
    bool peeking,
    double ghost,
  ) {
    return LayoutBuilder(
      builder: (context, c) {
        final pad = context.s(8);
        final trayH = (c.maxHeight * .26).clamp(context.s(120), context.s(400));
        final aspect = cols / rows;
        final gap = context.s(10);
        var bw = (c.maxWidth - pad * 2 - gap) / 2, bh = bw / aspect;
        final availH = c.maxHeight - trayH - pad * 3;
        if (bh > availH) {
          bh = availH;
          bw = bh * aspect;
        }
        final crops = [for (final i in imgs) coverCrop(i, aspect)];
        final cw = bw / cols, ch = bh / rows;
        return Padding(
          padding: EdgeInsets.all(pad),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var b = 0; b < 2; b++) ...[
                        if (b == 1) SizedBox(width: gap),
                        SizedBox(
                          key: boardKeys[b],
                          width: bw,
                          height: bh,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CustomPaint(
                                    painter: GridBoardPainter(
                                      src: imgs[b],
                                      crop: crops[b],
                                      cols: cols,
                                      rows: rows,
                                      shown: done
                                          ? {
                                              for (
                                                var i = 0;
                                                i < cols * rows;
                                                i++
                                              )
                                                i,
                                            }
                                          : _shown(b),
                                      ghost: ghost,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: PeekOverlay(
                                  src: imgs[b],
                                  crop: crops[b],
                                  show: peeking,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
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
                    slotBuilder: (ctx, id, slot) {
                      id as int;
                      if (id == draggingId) return const SizedBox.shrink();
                      final k = (slot * .94) / (cw > ch ? cw : ch);
                      return DragSource(
                        enabled: draggingId == null && !done,
                        sessionBuilder: (ctx) =>
                            _session(ctx, id, imgs, crops, cw, ch),
                        child: Center(
                          child: SizedBox(
                            width: cw * k,
                            height: ch * k,
                            child: _tile(id, imgs, crops),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tile(int id, List<ui.Image> imgs, List<Rect> crops) {
    final b = engine.boardOf(id);
    return TileView(
      src: imgs[b],
      crop: crops[b],
      cols: cols,
      rows: rows,
      id: engine.cellOf(id),
    );
  }

  DragSession _session(
    BuildContext context,
    int id,
    List<ui.Image> imgs,
    List<Rect> crops,
    double cw,
    double ch,
  ) {
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    setState(() => draggingId = id);
    return DragSession(
      feedback: _tile(id, imgs, crops),
      feedbackSize: Size(cw, ch),
      onDrop: (global) {
        final back = tray.centerOf(id);
        for (var b = 0; b < 2; b++) {
          final box =
              boardKeys[b].currentContext?.findRenderObject() as RenderBox?;
          if (box == null) continue;
          final local = box.globalToLocal(global);
          final col = (local.dx / cw).floor(), row = (local.dy / ch).floor();
          if (col < 0 || col >= cols || row < 0 || row >= rows) continue;
          final cell = row * cols + col;
          if (_shown(b).contains(cell)) return DropOutcome(settleTo: back);
          final session = ref.read(gameSessionProvider.notifier);
          final ok = engine.tryPlace(id, b, cell);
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
                session.setProgress(engine.placed.length);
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
        }
        return DropOutcome(settleTo: back);
      },
      onEnd: () {
        if (mounted) setState(() => draggingId = null);
      },
    );
  }
}
