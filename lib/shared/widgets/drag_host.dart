import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';

/// Result of a drop: where the dragged feedback should settle (global
/// coordinates of the feedback's anchor point) and what to do when it lands.
class DropOutcome {
  const DropOutcome({this.settleTo, this.onSettled});
  final Offset? settleTo;
  final VoidCallback? onSettled;
}

class DragSession {
  DragSession({
    required this.feedback,
    required this.feedbackSize,
    required this.onDrop,
    this.onEnd,
    this.lift = Offset.zero,
  });

  /// Widget rendered under the finger (kept at [feedbackSize]).
  final Widget feedback;
  final Size feedbackSize;

  /// Called on release with the global pointer position.
  final DropOutcome Function(Offset globalPointer) onDrop;

  /// Always called once at the very end (after settling) to un-hide sources.
  final VoidCallback? onEnd;

  /// Offset of the feedback centre relative to the pointer (e.g. lift above finger).
  final Offset lift;
}

/// Immediate, long-press-free drag layer shared by every game. Pointer routing
/// is attached to the global pointer router so the drag survives even if the
/// widget that started it rebuilds. Dragging does not use scroll views, so it
/// never competes with tray scrolling (trays are paginated).
class DragHost extends StatefulWidget {
  const DragHost({super.key, required this.child});
  final Widget child;

  static DragHostState of(BuildContext context) =>
      context.findAncestorStateOfType<DragHostState>()!;

  @override
  State<DragHost> createState() => DragHostState();
}

class DragHostState extends State<DragHost>
    with SingleTickerProviderStateMixin {
  DragSession? _session;
  int? _pointer;
  Offset _pos = Offset.zero; // global pointer position
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: GirDurations.settle,
  );
  Offset? _settleFrom, _settleTo;
  VoidCallback? _onSettled;
  final GlobalKey _key = GlobalKey();

  bool get dragging => _session != null && _pointer != null;

  /// Begin a drag from a pointer-down event.
  void begin(PointerDownEvent e, DragSession session) {
    if (_session != null) return; // one drag at a time (multi-touch safe)
    _settle.stop();
    setState(() {
      _session = session;
      _pointer = e.pointer;
      _pos = e.position;
    });
    GestureBinding.instance.pointerRouter.addRoute(e.pointer, _route);
  }

  void _route(PointerEvent e) {
    if (e is PointerMoveEvent) {
      setState(() => _pos = e.position);
    } else if (e is PointerUpEvent) {
      _release(e.position);
    } else if (e is PointerCancelEvent) {
      _release(_pos, cancelled: true);
    }
  }

  void _release(Offset at, {bool cancelled = false}) {
    final s = _session;
    final p = _pointer;
    if (s == null || p == null) return;
    GestureBinding.instance.pointerRouter.removeRoute(p, _route);
    _pointer = null;
    _pos = at;
    final outcome = cancelled ? const DropOutcome() : s.onDrop(at);
    if (outcome.settleTo != null) {
      _settleFrom = at;
      _settleTo = outcome.settleTo;
      _onSettled = outcome.onSettled;
      _settle.forward(from: 0).whenComplete(_finish);
      setState(() {});
    } else {
      outcome.onSettled?.call();
      _finish();
    }
  }

  void _finish() {
    final s = _session;
    if (s == null) return;
    final settled = _onSettled;
    _onSettled = null;
    try {
      settled?.call();
    } finally {
      // Even if the drop callback throws, release the drag so the game
      // keeps working.
      if (mounted) {
        setState(() {
          _session = null;
          _settleFrom = _settleTo = null;
        });
      }
      s.onEnd?.call();
    }
  }

  @override
  void dispose() {
    if (_pointer != null) {
      GestureBinding.instance.pointerRouter.removeRoute(_pointer!, _route);
    }
    _settle.dispose();
    super.dispose();
  }

  Offset get _anchor {
    if (_settleFrom != null && _settle.isAnimating) {
      return Offset.lerp(
        _settleFrom,
        _settleTo,
        Curves.easeOutCubic.transform(_settle.value),
      )!;
    }
    if (_settleTo != null && !_settle.isAnimating && _pointer == null) {
      return _settleTo!;
    }
    return _pos;
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    return Stack(
      key: _key,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: widget.child),
        if (s != null)
          AnimatedBuilder(
            animation: _settle,
            builder: (context, _) {
              final box = _key.currentContext?.findRenderObject() as RenderBox?;
              if (box == null) return const SizedBox.shrink();
              final local = box.globalToLocal(_anchor + s.lift);
              final lifted = _pointer != null;
              return Positioned(
                left: local.dx - s.feedbackSize.width / 2,
                top: local.dy - s.feedbackSize.height / 2,
                width: s.feedbackSize.width,
                height: s.feedbackSize.height,
                child: IgnorePointer(
                  child: AnimatedScale(
                    scale: lifted ? 1.06 : 1.0,
                    duration: GirDurations.fast,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: lifted
                            ? GirShadows.lifted
                            : GirShadows.piece,
                      ),
                      child: s.feedback,
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Wrap any widget to make it start a [DragSession] immediately on touch.
class DragSource extends StatelessWidget {
  const DragSource({
    super.key,
    required this.enabled,
    required this.sessionBuilder,
    required this.child,
    this.onTap,
  });
  final bool enabled;
  final DragSession Function(BuildContext context) sessionBuilder;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: enabled
          ? (e) => DragHost.of(context).begin(e, sessionBuilder(context))
          : null,
      child: child,
    );
  }
}
