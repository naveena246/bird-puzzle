import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/difficulty.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../engines/image_puzzle/jigsaw_engine.dart';
import '../../engines/image_puzzle/jigsaw_geometry.dart';
import '../../engines/image_puzzle/piece_renderer.dart';
import '../../engines/image_puzzle/puzzle_image.dart';
import '../../shared/controllers/game_session.dart';
import '../../shared/widgets/drag_host.dart';
import '../../shared/widgets/tray.dart';
import '../game_def.dart';

/// 01 · Classic Wildlife Jigsaw — real interlocking pieces generated at runtime.
class JigsawGame extends ConsumerStatefulWidget {
  const JigsawGame(this.args, {super.key});
  final GameArgs args;
  @override
  ConsumerState<JigsawGame> createState() => _JigsawGameState();
}

class _JigsawGameState extends ConsumerState<JigsawGame>
    with SingleTickerProviderStateMixin {
  late final JigsawEngine engine;
  late final JigsawGeometry geometry;
  late final int rows, cols;
  ui.Image? source;
  ui.Rect? crop;
  final Map<int, PieceVisual> visuals = {};
  double _renderedPpu = 0;
  int _renderToken = 0;
  final tray = TrayController();
  final boardKey = GlobalKey();
  final Set<int> shown = {}; // pieces visibly locked on the board
  int? draggingId;
  late final AnimationController reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  static const double cell = 100; // board units per cell

  @override
  void initState() {
    super.initState();
    final pieces =
        widget.args.pieces ??
        DifficultyRules.jigsawPieces(widget.args.difficulty);
    final size = jigsawSizeFor(pieces);
    final grid = PuzzleGrid.portrait(size.rows, size.cols);
    rows = grid.rows;
    cols = grid.cols;
    geometry = JigsawGeometry(
      rows: rows,
      cols: cols,
      cellW: cell,
      cellH: cell,
      seed: widget.args.seed,
    );
    engine = JigsawEngine(
      geometry: geometry,
      snapTolerance: DifficultyRules.snapTolerance(widget.args.difficulty),
      seed: widget.args.seed,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(gameSessionProvider.notifier).setTotal(engine.total);
      }
    });
    ref.read(puzzleImageProvider(widget.args.scene.asset).future).then((img) {
      if (!mounted) return;
      setState(() {
        source = img;
        crop = coverCrop(img, geometry.boardWidth / geometry.boardHeight);
      });
    });
  }

  @override
  void dispose() {
    reveal.dispose();
    for (final v in visuals.values) {
      v.image.dispose();
    }
    super.dispose();
  }

  Future<void> _ensureVisuals(double ppuLogical, double dpr) async {
    final ppu = (ppuLogical * dpr).clamp(0.3, 6.0);
    if (source == null ||
        (ppu - _renderedPpu).abs() / math.max(ppu, 0.01) < 0.12) {
      return;
    }
    _renderedPpu = ppu;
    final token = ++_renderToken;
    final fresh = <int, PieceVisual>{};
    for (var id = 0; id < engine.total; id++) {
      fresh[id] = await renderJigsawPiece(
        source: source!,
        sourceCrop: crop!,
        geometry: geometry,
        row: engine.rowOf(id),
        col: engine.colOf(id),
        ppu: ppu,
      );
      if (!mounted || token != _renderToken) return;
    }
    if (!mounted) return;
    final old = visuals.values.toList();
    setState(
      () => visuals
        ..clear()
        ..addAll(fresh),
    );
    for (final v in old) {
      v.image.dispose();
    }
  }

  DragSession _session(
    BuildContext context,
    int id,
    double ppu,
    Size slotSize,
  ) {
    final v = visuals[id]!;
    final size = Size(v.bounds.width * ppu, v.bounds.height * ppu);
    // Put the piece's cell-centre (not its bitmap centre) under the finger.
    final centreOffset = (engine.correctCenter(id) - v.bounds.center) * ppu;
    // The piece rides a little above the fingertip so a big touch never hides it.
    final up = Offset(0, -context.s(26));
    final lift = -centreOffset + up;
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    setState(() => draggingId = id);
    return DragSession(
      feedback: RawImage(
        image: v.image,
        width: size.width,
        height: size.height,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
      ),
      feedbackSize: size,
      lift: lift,
      onDrop: (global) {
        final box = boardKey.currentContext?.findRenderObject() as RenderBox?;
        if (box == null) return const DropOutcome();
        final local = box.globalToLocal(global + up);
        final boardPoint = Offset(local.dx / ppu, local.dy / ppu);
        final outcome = engine.tryPlace(id, boardPoint);
        final session = ref.read(gameSessionProvider.notifier);
        switch (outcome) {
          case PlaceOutcome.correct:
            session.addMove();
            final target = box.localToGlobal(engine.correctCenter(id) * ppu);
            return DropOutcome(
              settleTo: target - up,
              onSettled: () {
                audio.play(Sfx.snap);
                if (!mounted) return;
                setState(() => shown.add(id));
                session.setProgress(engine.placed.length);
                if (engine.isComplete) _finish();
              },
            );
          case PlaceOutcome.wrong:
          case PlaceOutcome.outside:
            if (outcome == PlaceOutcome.wrong) {
              session.addMove();
              audio.play(Sfx.wrong);
            }
            final slot = tray.centerOf(id);
            return DropOutcome(settleTo: slot == null ? null : slot - lift);
        }
      },
      onEnd: () {
        if (mounted) setState(() => draggingId = null);
      },
    );
  }

  void _finish() {
    reveal.forward();
    ref.read(audioProvider).play(Sfx.complete);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) ref.read(gameSessionProvider.notifier).complete();
    });
  }

  @override
  Widget build(BuildContext context) {
    final peeking = ref.watch(gameSessionProvider.select((s) => s.peeking));
    // A faint copy of the painting always sits behind the board as a guide.
    const ghost = true;
    return DragHost(
      child: LayoutBuilder(
        builder: (context, c) {
          final pad = context.s(8);
          final trayH = (c.maxHeight * .27).clamp(
            context.s(120),
            context.s(420),
          );
          final availW = c.maxWidth - pad * 2;
          final availH = c.maxHeight - trayH - pad * 3;
          final boardAspect = cols / rows;
          var bw = availW, bh = bw / boardAspect;
          if (bh > availH) {
            bh = availH;
            bw = bh * boardAspect;
          }
          final ppu = bw / (cols * cell);
          final dpr = MediaQuery.devicePixelRatioOf(context);
          if (source != null) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _ensureVisuals(ppu, dpr),
            );
          }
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
                      child: CustomPaint(
                        painter: _BoardPainter(
                          geometry: geometry,
                          ppu: ppu,
                          source: source,
                          crop: crop,
                          visuals: visuals,
                          shown: shown,
                          showGhost: ghost,
                          peeking: peeking,
                          reveal: reveal,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: pad),
                SizedBox(
                  height: trayH,
                  child: TrayPanel(
                    child: visuals.length < engine.total
                        ? const Center(
                            child: SizedBox.square(
                              dimension: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: GirColors.deepForest,
                              ),
                            ),
                          )
                        : PagedTray(
                            items: engine.loose,
                            controller: tray,
                            rows: engine.total > 24
                                ? 2
                                : (trayH > context.s(200) ? 2 : 1),
                            slotBuilder: (ctx, id, slot) =>
                                _slot(ctx, id as int, slot, ppu),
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

  Widget _slot(BuildContext context, int id, double slot, double ppu) {
    if (id == draggingId) return const SizedBox.shrink();
    final v = visuals[id]!;
    final fit = math.min(slot / v.bounds.width, slot / v.bounds.height) * .96;
    return DragSource(
      enabled: draggingId == null && !engine.isComplete,
      sessionBuilder: (ctx) => _session(ctx, id, ppu, Size.square(slot)),
      child: Center(
        child: RawImage(
          image: v.image,
          width: v.bounds.width * fit,
          height: v.bounds.height * fit,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.geometry,
    required this.ppu,
    required this.source,
    required this.crop,
    required this.visuals,
    required this.shown,
    required this.showGhost,
    required this.peeking,
    required this.reveal,
  }) : super(repaint: reveal);
  final JigsawGeometry geometry;
  final double ppu;
  final ui.Image? source;
  final ui.Rect? crop;
  final Map<int, PieceVisual> visuals;
  final Set<int> shown;
  final bool showGhost, peeking;
  final Animation<double> reveal;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(
      rect.inflate(4),
      const Radius.circular(10),
    );
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF3A2A1E));
    canvas.drawRect(rect, Paint()..color = const Color(0xFFD9C79F));
    canvas.save();
    canvas.clipRect(rect);
    // Ghost / peek reference image.
    if (source != null && (showGhost || peeking)) {
      canvas.drawImageRect(
        source!,
        crop!,
        rect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: peeking ? .95 : .22),
      );
    }
    // Slot outlines for the empty cells.
    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x66614535);
    canvas.save();
    canvas.scale(ppu);
    for (var r = 0; r < geometry.rows; r++) {
      for (var c = 0; c < geometry.cols; c++) {
        final id = r * geometry.cols + c;
        if (!shown.contains(id)) {
          canvas.drawPath(
            geometry.piecePath(r, c),
            guide..strokeWidth = 1.2 / ppu,
          );
        }
      }
    }
    canvas.restore();
    // Locked pieces.
    for (final id in shown) {
      final v = visuals[id];
      if (v == null) continue;
      final dst = Rect.fromLTWH(
        v.bounds.left * ppu,
        v.bounds.top * ppu,
        v.bounds.width * ppu,
        v.bounds.height * ppu,
      );
      canvas.drawImageRect(
        v.image,
        Rect.fromLTWH(
          0,
          0,
          v.image.width.toDouble(),
          v.image.height.toDouble(),
        ),
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    // Completion reveal: seamless full picture fades in over the pieces.
    if (reveal.value > 0 && source != null) {
      canvas.drawImageRect(
        source!,
        crop!,
        rect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: reveal.value),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = GirColors.gold.withValues(alpha: reveal.value),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BoardPainter old) => true;
}
