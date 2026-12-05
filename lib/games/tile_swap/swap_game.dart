import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_service.dart';
import '../../core/difficulty.dart';
import '../../core/theme/tokens.dart';
import '../../app/providers.dart';
import '../../engines/image_puzzle/grid_engines.dart';
import '../../engines/image_puzzle/puzzle_image.dart';
import '../../shared/controllers/game_session.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/drag_host.dart';
import '../../shared/widgets/frosted.dart';
import '../common/tile_view.dart';
import '../game_def.dart';

enum SwapMode { tile, strip, rotate }

/// Games 02 Tile Swap, 03 Strip Puzzle and 04 Rotate & Arrange share one
/// board: a cols×rows grid of pieces that glide to their new slot when two
/// pieces are exchanged. Rotate additionally accepts taps to turn a piece.
class SwapGame extends ConsumerStatefulWidget {
  const SwapGame(this.args, {super.key, required this.mode});
  final GameArgs args;
  final SwapMode mode;
  @override
  ConsumerState<SwapGame> createState() => _SwapGameState();
}

class _SwapGameState extends ConsumerState<SwapGame> {
  late final int cols, rows;
  late final double boardAspect; // width / height
  late final List<int> Function() _arr;
  late final int Function(int pos) _rot;
  late final bool Function(int, int) _swap;
  late final void Function(int pos)? _rotate;
  late final bool Function() _complete;
  late final int Function() _correct;
  late final List<int>
  turns; // cumulative quarter turns per piece id (for smooth display)
  int? draggingId;
  bool done = false;
  Offset? _down;

  @override
  void initState() {
    super.initState();
    final a = widget.args;
    switch (widget.mode) {
      case SwapMode.tile:
        final (c, r) = DifficultyRules.tileGrid(a.difficulty);
        cols = c;
        rows = r;
        final e = TileSwapEngine(cols: c, rows: r, seed: a.seed);
        _arr = () => e.arrangement;
        _rot = (_) => 0;
        _swap = (x, y) => e.swap(x, y);
        _rotate = null;
        _complete = () => e.isComplete;
        _correct = () => e.correct;
        turns = List.filled(c * r, 0);
        boardAspect = c / r;
      case SwapMode.strip:
        final n = DifficultyRules.stripCount(a.difficulty);
        final horizontal = a.seed.isOdd;
        cols = horizontal ? 1 : n;
        rows = horizontal ? n : 1;
        final e = StripEngine(count: n, horizontal: horizontal, seed: a.seed);
        _arr = () => e.order;
        _rot = (_) => 0;
        _swap = (x, y) => e.swap(x, y);
        _rotate = null;
        _complete = () => e.isComplete;
        _correct = () => e.correct;
        turns = List.filled(n, 0);
        boardAspect = .78;
      case SwapMode.rotate:
        final (c, r) = DifficultyRules.rotateGrid(a.difficulty);
        cols = c;
        rows = r;
        final e = RotateEngine(
          cols: c,
          rows: r,
          rotationChoices: DifficultyRules.rotationChoices(a.difficulty),
          seed: a.seed,
        );
        _arr = () => e.arrangement;
        _rot = (p) => e.rotation[p];
        _swap = (x, y) => e.swap(x, y);
        _rotate = e.rotate;
        _complete = () => e.isComplete;
        _correct = () => e.correct;
        turns = List<int>.generate(
          c * r,
          (id) => e.rotation[e.arrangement.indexOf(id)],
        );
        boardAspect = c / r;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameSessionProvider.notifier).setTotal(cols * rows);
      _sync();
      if (widget.mode == SwapMode.rotate) _showHelp();
    });
  }

  /// "Tap the square to turn it", shown each time Rotate & Arrange opens.
  void _showHelp() {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final session = ref.read(gameSessionProvider.notifier);
    session.hold(); // reading the help does not use up the game's time
    showFrosted<void>(
      context,
      builder: (ctx) => FrostedNotice(
        icon: Icons.touch_app_rounded,
        title: l.rotateHelpTitle,
        body: l.rotateHelpBody,
        buttonLabel: l.gotIt,
        onDone: () => Navigator.of(ctx).pop(),
      ),
    ).whenComplete(session.release);
  }

  void _sync() {
    if (!mounted) return;
    final s = ref.read(gameSessionProvider.notifier);
    s.setProgress(_correct());
    if (_complete() && !done) {
      done = true;
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) s.complete();
      });
      setState(() {});
    }
  }

  int _posOf(int id) => _arr().indexOf(id);

  @override
  Widget build(BuildContext context) {
    final peeking = ref.watch(gameSessionProvider.select((s) => s.peeking));
    return DragHost(
      child: PictureLoader(
        asset: widget.args.scene.asset,
        builder: (context, img) => LayoutBuilder(
          builder: (context, c) {
            final pad = 10.0;
            var bw = c.maxWidth - pad * 2, bh = bw / boardAspect;
            if (bh > c.maxHeight - pad * 2) {
              bh = c.maxHeight - pad * 2;
              bw = bh * boardAspect;
            }
            final crop = coverCrop(img, boardAspect);
            final cw = bw / cols, ch = bh / rows;
            return Center(
              child: _board(context, img, crop, bw, bh, cw, ch, peeking),
            );
          },
        ),
      ),
    );
  }

  Widget _board(
    BuildContext context,
    ui.Image img,
    Rect crop,
    double bw,
    double bh,
    double cw,
    double ch,
    bool peeking,
  ) {
    final boardKey = _boardKey;
    final arr = _arr();
    return Container(
      key: boardKey,
      width: bw,
      height: bh,
      decoration: BoxDecoration(
        color: const Color(0xFF3A2A1E),
        borderRadius: BorderRadius.circular(8),
        boxShadow: GirShadows.soft,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var id = 0; id < cols * rows; id++)
            _piece(context, img, crop, id, arr, cw, ch),
          Positioned.fill(
            child: PeekOverlay(src: img, crop: crop, show: peeking || done),
          ),
          if (done)
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: GirColors.gold, width: 5),
                ),
                child: const SizedBox.expand(),
              ),
            ),
        ],
      ),
    );
  }

  final _boardKey = GlobalKey();

  Widget _piece(
    BuildContext context,
    ui.Image img,
    Rect crop,
    int id,
    List<int> arr,
    double cw,
    double ch,
  ) {
    final pos = _posOf(id);
    final left = (pos % cols) * cw, top = (pos ~/ cols) * ch;
    final hidden = draggingId == id;
    final correct = arr[pos] == pos && _rot(pos) % 4 == 0;
    return AnimatedPositioned(
      key: ValueKey(id),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      left: left,
      top: top,
      width: cw,
      height: ch,
      child: Opacity(
        opacity: hidden ? 0 : 1,
        child: DragSource(
          enabled: !done && draggingId == null,
          sessionBuilder: (ctx) => _session(ctx, id, img, crop, cw, ch),
          child: Listener(
            onPointerDown: (e) => _down = e.position,
            child: AnimatedRotation(
              turns: turns[id] / 4,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              child: TileView(
                src: img,
                crop: crop,
                cols: cols,
                rows: rows,
                id: id,
                correct: correct && widget.args.difficulty.index < 3 && !done,
              ),
            ),
          ),
        ),
      ),
    );
  }

  DragSession _session(
    BuildContext context,
    int id,
    ui.Image img,
    Rect crop,
    double cw,
    double ch,
  ) {
    final audio = ref.read(audioProvider);
    audio.play(Sfx.pickup);
    final startPoint = _down;
    setState(() => draggingId = id);
    final turnsNow = turns[id];
    return DragSession(
      feedback: Transform.rotate(
        angle: turnsNow * math.pi / 2,
        child: TileView(src: img, crop: crop, cols: cols, rows: rows, id: id),
      ),
      feedbackSize: Size(cw, ch),
      onDrop: (global) {
        final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
        final session = ref.read(gameSessionProvider.notifier);
        final from = _posOf(id);
        final fromCentre = box?.localToGlobal(
          Offset((from % cols + .5) * cw, (from ~/ cols + .5) * ch),
        );
        // A tap (barely moved) turns the piece in Rotate mode.
        final isTap = startPoint != null && (global - startPoint).distance < 14;
        if (isTap && _rotate != null) {
          _rotate(from);
          turns[id] += 1;
          session.addMove();
          audio.play(Sfx.click);
          return DropOutcome(settleTo: fromCentre, onSettled: _afterChange);
        }
        if (box == null) return DropOutcome(settleTo: fromCentre);
        final local = box.globalToLocal(global);
        final col = (local.dx / cw).floor(), row = (local.dy / ch).floor();
        if (col < 0 || col >= cols || row < 0 || row >= rows) {
          return DropOutcome(settleTo: fromCentre);
        }
        final to = row * cols + col;
        if (to == from) return DropOutcome(settleTo: fromCentre);
        _swap(from, to);
        session.addMove();
        audio.play(Sfx.snap);
        setState(() {});
        final toCentre = box.localToGlobal(
          Offset((to % cols + .5) * cw, (to ~/ cols + .5) * ch),
        );
        return DropOutcome(settleTo: toCentre, onSettled: _afterChange);
      },
      onEnd: () {
        if (mounted) setState(() => draggingId = null);
        _sync();
      },
    );
  }

  void _afterChange() {
    if (mounted) setState(() {});
  }
}
