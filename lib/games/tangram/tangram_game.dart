import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/difficulty.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../engines/object_placement/placement_engine.dart';
import '../../shared/controllers/game_session.dart';
import '../../shared/widgets/drag_host.dart';
import '../../shared/widgets/surfaces.dart';
import '../../shared/widgets/tray.dart';
import '../game_def.dart';
import 'tangram_figures.dart';

const _pieceColors = {
  'LT1': Color(0xFFE8B653),
  'LT2': Color(0xFFBE7048),
  'MT': Color(0xFF809B57),
  'ST1': Color(0xFF6C9DAB),
  'ST2': Color(0xFF68784A),
  'SQ': Color(0xFF8A5C3B),
  'PAR': Color(0xFFD08A9B),
};

Rect boundsOfPoints(List<Offset> pts) {
  var r = Rect.fromPoints(pts.first, pts.first);
  for (final p in pts) {
    r = r.expandToInclude(Rect.fromPoints(p, p));
  }
  return r;
}

Path polyPath(
  List<Offset> pts, {
  Offset origin = Offset.zero,
  double scale = 1,
}) {
  final p = Path()
    ..moveTo(
      (pts.first.dx - origin.dx) * scale,
      (pts.first.dy - origin.dy) * scale,
    );
  for (final q in pts.skip(1)) {
    p.lineTo((q.dx - origin.dx) * scale, (q.dy - origin.dy) * scale);
  }
  return p..close();
}

/// Pieces that look identical (same shape, same orientation) are interchangeable.
String tangramGroup(String name, List<Offset> pts) {
  final b = boundsOfPoints(pts);
  final sig = [
    for (final p in pts)
      '${((p.dx - b.left) * 1000).round()},${((p.dy - b.top) * 1000).round()}',
  ]..sort();
  return '${name.replaceAll(RegExp(r'\d'), '')}:${sig.join(';')}';
}

/// 06 · Wildlife Tangram — seven geometric pieces fill a silhouette.
class TangramGame extends ConsumerStatefulWidget {
  const TangramGame(this.args, {super.key});
  final GameArgs args;
  @override
  ConsumerState<TangramGame> createState() => _TangramGameState();
}

class _TangramGameState extends ConsumerState<TangramGame> {
  late final TangramFigure figure;
  late final ObjectPlacementEngine engine;
  late final Map<String, Rect> bounds;
  final tray = TrayController();
  final boardKey = GlobalKey();
  String? dragging;
  bool done = false;

  static double _tol(Difficulty d) => switch (d) {
    Difficulty.beginner => .12,
    Difficulty.easy => .1,
    Difficulty.medium => .085,
    Difficulty.advanced => .07,
    Difficulty.expert => .06,
  };

  @override
  void initState() {
    super.initState();
    figure = tangramFigures[(widget.args.seed ~/ 3) % tangramFigures.length];
    bounds = {
      for (final e in figure.pieces.entries) e.key: boundsOfPoints(e.value),
    };
    final tol = _tol(widget.args.difficulty);
    engine = ObjectPlacementEngine(
      items: [
        for (final e in figure.pieces.entries)
          PlaceItem(e.key, tangramGroup(e.key, e.value)),
      ],
      spots: [
        for (final e in figure.pieces.entries)
          PlaceSpot.circle(
            e.key,
            tangramGroup(e.key, e.value),
            bounds[e.key]!.center,
            tol,
          ),
      ],
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(gameSessionProvider.notifier).setTotal(engine.total);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final peeking = ref.watch(gameSessionProvider.select((s) => s.peeking));
    final guide = DifficultyRules.tangramGhostLevel(widget.args.difficulty);
    return DragHost(
      child: LayoutBuilder(
        builder: (context, c) {
          final pad = context.s(8);
          final trayH = (c.maxHeight * .24).clamp(
            context.s(110),
            context.s(360),
          );
          final side = math.min(
            c.maxWidth - pad * 2,
            c.maxHeight - trayH - pad * 3,
          );
          return Padding(
            padding: EdgeInsets.all(pad),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: ParchmentPanel(
                      padding: EdgeInsets.zero,
                      color: const Color(0xFFEFE0B8),
                      child: SizedBox.square(
                        key: boardKey,
                        dimension: side,
                        child: CustomPaint(
                          painter: _BoardPainter(
                            figure,
                            engine.placed.keys.toSet(),
                            guide: guide,
                            peek: peeking,
                            done: done,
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
                    child: engine.loose.isEmpty
                        ? const TrayDone()
                        : PagedTray(
                            items: [for (final i in engine.loose) i.id],
                            controller: tray,
                            rows: trayH > context.s(200) ? 2 : 1,
                            slotBuilder: (ctx, id, slot) {
                              id as String;
                              if (id == dragging) {
                                return const SizedBox.shrink();
                              }
                              final b = bounds[id]!;
                              // Show every tray piece at the same scale so sizes can be compared.
                              final k = slot * .9 / .42;
                              return DragSource(
                                enabled: dragging == null && !done,
                                sessionBuilder: (ctx) =>
                                    _session(ctx, id, side),
                                child: Center(
                                  child: _pieceView(
                                    id,
                                    b.width * k,
                                    b.height * k,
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
      ),
    );
  }

  Widget _pieceView(String id, double w, double h) => SizedBox(
    width: w,
    height: h,
    child: CustomPaint(
      painter: _PiecePainter(
        figure.pieces[id]!,
        bounds[id]!,
        _pieceColors[id]!,
      ),
    ),
  );

  DragSession _session(BuildContext context, String id, double side) {
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    setState(() => dragging = id);
    final b = bounds[id]!;
    return DragSession(
      feedback: _pieceView(id, b.width * side, b.height * side),
      feedbackSize: Size(b.width * side, b.height * side),
      onDrop: (global) {
        final box = boardKey.currentContext?.findRenderObject() as RenderBox?;
        final back = tray.centerOf(id);
        if (box == null) return DropOutcome(settleTo: back);
        final local = box.globalToLocal(global);
        final session = ref.read(gameSessionProvider.notifier);
        final spot = engine.tryPlace(
          id,
          Offset(local.dx / side, local.dy / side),
        );
        session.addMove();
        if (spot == null) {
          audio.play(Sfx.wrong);
          return DropOutcome(settleTo: back);
        }
        final landed = spot.id;
        return DropOutcome(
          settleTo: box.localToGlobal(
            Offset(spot.center.dx * side, spot.center.dy * side),
          ),
          onSettled: () {
            audio.play(Sfx.snap);
            if (!mounted) return;
            setState(() {});
            session.setProgress(engine.progress);
            if (engine.isComplete) {
              setState(() => done = true);
              Future.delayed(const Duration(milliseconds: 800), () {
                if (mounted) session.complete();
              });
            }
            assert(landed.isNotEmpty);
          },
        );
      },
      onEnd: () {
        if (mounted) setState(() => dragging = null);
      },
    );
  }
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.pts, this.bounds, this.color);
  final List<Offset> pts;
  final Rect bounds;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / bounds.width;
    final path = polyPath(pts, origin: bounds.topLeft, scale: k);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.black.withValues(alpha: .35),
    );
  }

  @override
  bool shouldRepaint(_PiecePainter o) => false;
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(
    this.figure,
    this.placed, {
    required this.guide,
    required this.peek,
    required this.done,
  });
  final TangramFigure figure;
  final Set<String> placed;
  final int guide; // 2 coloured guide, 1 outlines, 0 silhouette only
  final bool peek, done;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Path union = Path();
    for (final pts in figure.pieces.values) {
      union = Path.combine(PathOperation.union, union, polyPath(pts, scale: s));
    }
    canvas.drawPath(union, Paint()..color = const Color(0xFF6A5340));
    for (final e in figure.pieces.entries) {
      final path = polyPath(e.value, scale: s);
      if (placed.contains(e.key) || peek || done) {
        canvas.drawPath(path, Paint()..color = _pieceColors[e.key]!);
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.black.withValues(alpha: .35),
        );
      } else if (guide == 2) {
        canvas.drawPath(
          path,
          Paint()..color = _pieceColors[e.key]!.withValues(alpha: .45),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = Colors.white.withValues(alpha: .6),
        );
      } else if (guide == 1) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = Colors.white.withValues(alpha: .55),
        );
      }
    }
    if (done) {
      canvas.drawPath(
        union,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeJoin = StrokeJoin.round
          ..color = GirColors.gold,
      );
    }
  }

  @override
  bool shouldRepaint(_BoardPainter o) => true;
}
