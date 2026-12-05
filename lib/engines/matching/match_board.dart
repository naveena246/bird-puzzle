import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../shared/controllers/game_session.dart';
import '../../shared/widgets/drag_host.dart';
import '../../shared/widgets/frosted.dart';
import '../../shared/widgets/tray.dart';
import 'matching_engine.dart';

typedef DragLook = Widget Function(
  BuildContext context,
  String id,
  double size,
);
typedef TargetLook = Widget Function(
  BuildContext context,
  String id,
  double w,
  double h,
  List<String> placed,
);

/// Reusable matching surface: targets on top, draggable items in a paged
/// tray below. Each game only supplies the engine and the two looks.
class MatchBoard extends ConsumerStatefulWidget {
  const MatchBoard({
    super.key,
    required this.engine,
    required this.dragLook,
    required this.targetLook,
    this.targetCols = 2,
    this.targetAspect = 1,
    this.message,
    this.onCorrect,
    this.dragScale = .8,
  });
  final MatchingEngine engine;
  final DragLook dragLook;
  final TargetLook targetLook;
  final int targetCols;
  final double targetAspect; // w / h
  final double dragScale;

  /// Optional text shown after a correct match (e.g. a footprint tip).
  final String? Function(BuildContext context, String drag, String target)?
  message;
  final void Function(String drag, String target)? onCorrect;

  @override
  ConsumerState<MatchBoard> createState() => _MatchBoardState();
}

class _MatchBoardState extends ConsumerState<MatchBoard> {
  final tray = TrayController();
  final _keys = <String, GlobalKey>{};
  String? dragging;
  String? flash; // target that just rejected a drop
  String? note;
  int _noteToken = 0;
  int _flashToken = 0;
  bool done = false;

  MatchingEngine get e => widget.engine;
  GlobalKey _key(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameSessionProvider.notifier).setTotal(e.total);
    });
  }

  void _showNote(String text) {
    final t = ++_noteToken;
    setState(() => note = text);
    Future.delayed(const Duration(seconds: 6), () {
      if (mounted && t == _noteToken) setState(() => note = null);
    });
  }

  String? _targetAt(Offset global) {
    for (final t in e.targets) {
      final box = _keys[t]?.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final r = box.localToGlobal(Offset.zero) & box.size;
      if (r.inflate(4).contains(global)) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return DragHost(
      child: LayoutBuilder(
        builder: (context, c) {
          final pad = context.s(8);
          final trayH = (c.maxHeight * .24).clamp(
            context.s(110),
            context.s(360),
          );
          final availH = c.maxHeight - trayH - pad * 3;
          final gap = context.s(10);
          final cols = widget.targetCols.clamp(1, e.targets.length);
          final rowsN = (e.targets.length / cols).ceil();
          var tw = (c.maxWidth - pad * 2 - gap * (cols - 1)) / cols;
          var th = tw / widget.targetAspect;
          if (th * rowsN + gap * (rowsN - 1) > availH) {
            th = (availH - gap * (rowsN - 1)) / rowsN;
            tw = th * widget.targetAspect;
          }
          final dragSize = (tw < th ? tw : th) * widget.dragScale;
          return Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: EdgeInsets.all(pad),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          runAlignment: WrapAlignment.center,
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final t in e.targets)
                              AnimatedContainer(
                                key: _key(t),
                                duration: GirDurations.medium,
                                width: tw,
                                height: th,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    context.s(GirRadii.md),
                                  ),
                                  boxShadow: flash == t
                                      ? const [
                                          BoxShadow(
                                            color: GirColors.gentleWrong,
                                            blurRadius: 14,
                                            spreadRadius: 3,
                                          ),
                                        ]
                                      : GirShadows.soft,
                                ),
                                child: _wrongCue(
                                  context,
                                  t,
                                  widget.targetLook(
                                    context,
                                    t,
                                    tw,
                                    th,
                                    e.placedOn(t),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: pad),
                    SizedBox(
                      height: trayH,
                      child: TrayPanel(
                        child: e.loose.isEmpty
                            ? const TrayDone()
                            : PagedTray(
                                items: e.loose,
                                controller: tray,
                                rows: trayH > context.s(200) ? 2 : 1,
                                slotBuilder: (ctx, id, slot) {
                                  id as String;
                                  if (id == dragging) {
                                    return const SizedBox.shrink();
                                  }
                                  return DragSource(
                                    enabled: dragging == null && !done,
                                    sessionBuilder: (ctx) =>
                                        _session(ctx, id, dragSize),
                                    child: Center(
                                      child: SizedBox.square(
                                        dimension: slot * .94,
                                        child: widget.dragLook(
                                          ctx,
                                          id,
                                          slot * .94,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              if (note != null) _noteOverlay(context),
            ],
          );
        },
      ),
    );
  }

  /// A wrong drop is shown, not just heard: the target shakes, glows red and
  /// shows a cross for a moment.
  Widget _wrongCue(BuildContext context, String t, Widget child) {
    if (flash != t) return child;
    final radius = BorderRadius.circular(context.s(GirRadii.md));
    return TweenAnimationBuilder<double>(
      key: ValueKey('wrong-$_flashToken'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      builder: (context, v, _) {
        // Three quick shakes that die away.
        final dx = math.sin(v * math.pi * 6) * (1 - v) * context.s(9);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    color: const Color(0xFFE5534B).withValues(alpha: .28),
                    border: Border.all(
                      color: const Color(0xFFE5534B),
                      width: context.s(3),
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: context.s(40),
                      shadows: const [Shadow(blurRadius: 8)],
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

  /// A tip (for example about a footprint) as a centred frosted popup.
  Widget _noteOverlay(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      FrostedBackdrop(
        sigma: 10,
        dim: .32,
        onTap: () => setState(() => note = null),
      ),
      Center(
        child: Padding(
          padding: EdgeInsets.all(context.s(20)),
          child: GestureDetector(
            onTap: () => setState(() => note = null),
            child: FrostedPanel(
              maxWidth: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lightbulb_rounded,
                    color: GirColors.gold,
                    size: context.s(36),
                  ),
                  SizedBox(height: context.s(10)),
                  Text(
                    note!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.s(17),
                      height: 1.3,
                      color: GirColors.ivory,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );

  DragSession _session(BuildContext context, String id, double size) {
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    setState(() => dragging = id);
    final up = Offset(0, -context.s(34));
    return DragSession(
      feedback: widget.dragLook(context, id, size),
      feedbackSize: Size.square(size),
      lift: up,
      onDrop: (global) {
        final session = ref.read(gameSessionProvider.notifier);
        final back = tray.centerOf(id);
        final t = _targetAt(global + up);
        if (t == null) {
          return DropOutcome(settleTo: back == null ? null : back - up);
        }
        final ok = e.tryPlace(id, t);
        session.addMove();
        if (ok) {
          final box = _keys[t]!.currentContext!.findRenderObject() as RenderBox;
          final centre = box.localToGlobal(box.size.center(Offset.zero));
          return DropOutcome(
            settleTo: centre - up,
            onSettled: () {
              audio.play(Sfx.snap);
              if (!mounted) return;
              widget.onCorrect?.call(id, t);
              // `this.context`, not the drag-source `context`: that tray slot
              // is removed as soon as its piece is placed.
              final msg = widget.message?.call(this.context, id, t);
              // No tip on the final match: the finish message comes straight
              // after it, and a tip would only delay that.
              if (msg != null && !e.isComplete) _showNote(msg);
              setState(() {});
              session.setProgress(e.progress);
              if (e.isComplete) {
                setState(() => done = true);
                Future.delayed(const Duration(milliseconds: 700), () {
                  if (mounted) session.complete();
                });
              }
            },
          );
        }
        audio.play(Sfx.wrong);
        setState(() {
          flash = t;
          _flashToken++;
        });
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted) setState(() => flash = null);
        });
        return DropOutcome(settleTo: back == null ? null : back - up);
      },
      onEnd: () {
        if (mounted) setState(() => dragging = null);
      },
    );
  }
}
