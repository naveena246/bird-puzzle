import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/difficulty.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../data/models/wildlife.dart';
import '../../features/game_completion/completion_overlay.dart';
import '../../features/settings/settings_sheet.dart';
import '../../games/game_def.dart';
import '../../l10n/gen/app_localizations.dart';
import '../controllers/game_session.dart';
import '../controllers/picture_shuffle.dart';
import 'brand_logo.dart';
import 'frosted.dart';
import 'gir_button.dart';
import 'side_scroll.dart';
import 'surfaces.dart';

/// Wraps EVERY game with the same chrome: title sign, Gujarat Tourism brand,
/// home/back, timer, progress, moves, difficulty, hint, setup, restart, next.
class GameShell extends ConsumerStatefulWidget {
  const GameShell({
    super.key,
    required this.def,
    required this.wildlife,
    required this.onHome,
    required this.onExit,
  });
  final GameDef def;
  final WildlifeData wildlife;

  /// Back to the chooser (the back arrow).
  final VoidCallback onHome;

  /// Finished (Done, or the finish message timing out): back to the game
  /// chooser, where the visitor left off.
  final VoidCallback onExit;

  @override
  ConsumerState<GameShell> createState() => _GameShellState();
}

class _GameShellState extends ConsumerState<GameShell> {
  Difficulty difficulty = Difficulty.easy;
  late int sceneIndex;
  int round = 0;
  int? pieces;
  bool setupOpen = false;
  bool timeUp = false;

  GameArgs get args => GameArgs(
    difficulty: difficulty,
    sceneIndex: sceneIndex,
    round: round,
    wildlife: widget.wildlife,
    pieces: pieces,
  );

  @override
  void initState() {
    super.initState();
    // Every time a game opens it starts on a different painting.
    sceneIndex = ref
        .read(pictureShuffleProvider)
        .next(widget.wildlife.scenes.length);
  }

  void _onBack() {
    if (setupOpen) {
      _closeSetup();
      return;
    }
    if (ref.read(gameSessionProvider).completed) {
      widget.onHome();
      return;
    }
    _confirmLeave();
  }

  /// The setup drawer stops the game clock like any popup.
  void _openSetup() {
    if (setupOpen) return;
    ref.read(gameSessionProvider.notifier).hold();
    setState(() => setupOpen = true);
  }

  void _closeSetup() {
    if (!setupOpen) return;
    ref.read(gameSessionProvider.notifier).release();
    setState(() => setupOpen = false);
  }

  /// Runs a popup with the game clock stopped, so reading it costs no time.
  Future<T> _paused<T>(Future<T> Function() open) async {
    final session = ref.read(gameSessionProvider.notifier);
    session.hold();
    try {
      return await open();
    } finally {
      session.release();
    }
  }

  /// "Are you sure?" before abandoning a game in progress.
  Future<void> _confirmLeave() async {
    final l = AppLocalizations.of(context);
    ref.read(audioProvider).play(Sfx.click);
    final leave = await _paused(
      () => showFrosted<bool>(
        context,
        builder: (ctx) => FrostedConfirm(
          icon: Icons.exit_to_app_rounded,
          title: l.leaveTitle,
          body: l.leaveBody,
          cancelLabel: l.keepPlaying,
          confirmLabel: l.leaveGame,
          onCancel: () => Navigator.of(ctx).pop(false),
          onConfirm: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    if (leave == true && mounted) widget.onHome();
  }

  /// Restart or shuffle. Doing it part-way through a game throws the progress
  /// away, so the visitor is asked first.
  Future<void> _askRestart({bool nextScene = false}) async {
    final s = ref.read(gameSessionProvider);
    if (s.moves == 0 || s.completed || timeUp) {
      _restart(nextScene: nextScene);
      return;
    }
    final l = AppLocalizations.of(context);
    ref.read(audioProvider).play(Sfx.click);
    final go = await _paused(
      () => showFrosted<bool>(
        context,
        builder: (ctx) => FrostedConfirm(
          icon: nextScene ? Icons.shuffle_rounded : Icons.refresh_rounded,
          title: l.newPuzzleTitle,
          body: l.newPuzzleBody,
          cancelLabel: l.keepPlaying,
          confirmLabel: l.startNew,
          onCancel: () => Navigator.of(ctx).pop(false),
          onConfirm: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    if (go == true && mounted) _restart(nextScene: nextScene);
  }

  void _restart({bool nextScene = false}) {
    _closeSetup();
    setState(() {
      timeUp = false;
      round++;
      if (nextScene) {
        sceneIndex = ref
            .read(pictureShuffleProvider)
            .next(widget.wildlife.scenes.length);
      }
    });
    ref.invalidate(gameSessionProvider);
    ref.read(audioProvider).play(Sfx.click);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(gameSessionProvider);
    final locale = ref.watch(localeProvider);
    ref.listen(gameSessionProvider.select((s) => s.completed), (prev, now) {
      if (now) ref.read(audioProvider).play(Sfx.complete);
    });
    // One game cannot hold a visitor for ever (1:30; the jigsaw gets more
    // time the more pieces it has).
    final limit = DifficultyRules.timeLimit(
      difficulty,
      jigsawPieces: widget.def.hasPieceCounts
          ? (pieces ?? DifficultyRules.jigsawPieces(difficulty))
          : null,
    );
    ref.listen(
      gameSessionProvider.select((s) => !s.completed && s.elapsed >= limit),
      (prev, over) {
        if (over && !timeUp) setState(() => timeUp = true);
      },
    );
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height * 1.05;
    final game = KeyedSubtree(
      key: ValueKey('${widget.def.id}-${args.key}'),
      child: widget.def.builder(args),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ForestBackdrop(imageOpacity: .22),
          SafeArea(
            child: wide
                // Landscape: the game takes the full height on the left; the
                // title, timer, progress and buttons stack on the right.
                ? Row(
                    children: [
                      Expanded(child: game),
                      _sidePanel(context, l, session, limit, size.width),
                    ],
                  )
                : Column(
                    children: [
                      _header(context, l),
                      _stats(context, l, session, limit),
                      Expanded(child: game),
                      _dock(context, l, session),
                    ],
                  ),
          ),
          if (setupOpen)
            _SetupDrawer(
              def: widget.def,
              wildlife: widget.wildlife,
              difficulty: difficulty,
              sceneIndex: sceneIndex,
              pieces: pieces,
              locale: locale,
              onClose: _closeSetup,
              onApply: (d, s, p) {
                _closeSetup();
                setState(() {
                  difficulty = d;
                  sceneIndex = s;
                  pieces = p;
                  round++;
                  timeUp = false;
                });
                ref.invalidate(gameSessionProvider);
              },
            ),
          if (session.completed)
            CompletionOverlay(
              // Its own key, so it never inherits the "time's up" countdown.
              key: const ValueKey('well-done'),
              onExit: widget.onExit,
              onReplay: () => _restart(nextScene: true),
            )
          else if (timeUp)
            CompletionOverlay(
              key: const ValueKey('time-up'),
              title: l.timeUpTitle,
              message: l.timeUpHint,
              icon: Icons.timer_outlined,
              celebrate: false,
              onExit: widget.onExit,
              onReplay: () => _restart(),
            ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations l) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.s(10),
        context.s(8),
        context.s(10),
        0,
      ),
      child: Row(
        children: [
          RoundIconButton(
            icon: Icons.arrow_back_rounded,
            onPressed: _onBack,
            tooltip: l.back,
          ),
          SizedBox(width: context.s(8)),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                WoodSign(
                  text: widget.def.title(l),
                  fontSize: 20,
                  maxLines: 1,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(16),
                    vertical: context.s(6),
                  ),
                ),
                SizedBox(height: context.s(3)),
                Text(
                  l.tourismBrand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: context.s(11),
                    letterSpacing: 1.2,
                    color: GirColors.sandstone,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: context.s(8)),
          // The logo is the Settings button.
          BrandLogo(
            onTap: () => _paused(() => showSettingsSheet(context)),
            semanticLabel: l.settings,
          ),
        ],
      ),
    );
  }

  /// Landscape: the controls in a column down the right edge.
  Widget _sidePanel(
    BuildContext context,
    AppLocalizations l,
    SessionState s,
    Duration limit,
    double screenWidth,
  ) {
    final width = (screenWidth * .27).clamp(context.s(200), context.s(300));
    return SizedBox(
      width: width,
      child: SideScroll(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.s(4),
            context.s(8),
            context.s(12),
            context.s(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  RoundIconButton(
                    icon: Icons.arrow_back_rounded,
                    onPressed: _onBack,
                    tooltip: l.back,
                  ),
                  const Spacer(),
                  // The logo is the Settings button.
                  BrandLogo(
                    onTap: () => _paused(() => showSettingsSheet(context)),
                    semanticLabel: l.settings,
                  ),
                ],
              ),
              SizedBox(height: context.s(6)),
              // One line, however long the name is in the chosen language.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: WoodSign(
                  text: widget.def.title(l),
                  fontSize: 19,
                  maxLines: 1,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(12),
                    vertical: context.s(6),
                  ),
                ),
              ),
              SizedBox(height: context.s(8)),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: context.s(6),
                runSpacing: context.s(6),
                children: [
                  _chip(
                    context,
                    Icons.timer_outlined,
                    formatDuration(
                      limit > s.elapsed ? limit - s.elapsed : Duration.zero,
                    ),
                    small: true,
                  ),
                  _chip(
                    context,
                    Icons.swipe_rounded,
                    '${l.moves} ${s.moves}',
                    small: true,
                  ),
                  _chip(
                    context,
                    Icons.speed_rounded,
                    difficulty.label(l),
                    small: true,
                  ),
                ],
              ),
              SizedBox(height: context.s(8)),
              _Progress(done: s.done, total: s.total),
              SizedBox(height: context.s(8)),
              _dock(context, l, s, wide: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stats(
    BuildContext context,
    AppLocalizations l,
    SessionState s,
    Duration limit,
  ) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.s(14),
        context.s(8),
        context.s(14),
        context.s(2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Counts down, so the visitor can see how long is left.
              _chip(
                context,
                Icons.timer_outlined,
                formatDuration(
                  limit > s.elapsed ? limit - s.elapsed : Duration.zero,
                ),
              ),
              _chip(context, Icons.swipe_rounded, '${l.moves} ${s.moves}'),
              _chip(context, Icons.speed_rounded, difficulty.label(l)),
            ],
          ),
          SizedBox(height: context.s(6)),
          _Progress(done: s.done, total: s.total),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context,
    IconData icon,
    String text, {
    bool small = false,
  }) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.s(small ? 8 : 10),
      vertical: context.s(small ? 3 : 5),
    ),
    decoration: BoxDecoration(
      color: const Color(0x66000000),
      borderRadius: BorderRadius.circular(context.s(GirRadii.pill)),
      border: Border.all(color: Colors.white24),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: context.s(small ? 14 : 16), color: GirColors.gold),
        SizedBox(width: context.s(5)),
        Text(
          text,
          style: TextStyle(
            fontSize: context.s(small ? 13 : 14),
            fontWeight: FontWeight.w700,
            color: GirColors.ivory,
          ),
        ),
      ],
    ),
  );

  /// The hint, setup, restart and next buttons. In a row along the bottom
  /// (portrait), or two to a row in the side panel ([wide], landscape).
  Widget _dock(
    BuildContext context,
    AppLocalizations l,
    SessionState s, {
    bool wide = false,
  }) {
    final limit = DifficultyRules.hintsAllowed(difficulty);
    final hintEnabled = limit == null || s.peeksUsed < limit;
    final hint = _HoldButton(
      semantics: l.hint,
      label: limit == null ? '' : '${limit - s.peeksUsed}',
      icon: Icons.visibility_rounded,
      enabled: hintEnabled && !s.completed,
      onChanged: (on) {
        ref.read(gameSessionProvider.notifier).peek(on);
        if (on) ref.read(audioProvider).play(Sfx.click);
      },
    );
    final setup = Semantics(
      button: true,
      label: l.setup,
      child: GirButton(
        label: '',
        icon: Icons.tune_rounded,
        onPressed: _openSetup,
        style: GirButtonStyle.wood,
        compact: true,
        expand: true,
      ),
    );
    final restart = Semantics(
      button: true,
      label: l.restart,
      child: GirButton(
        label: '',
        icon: Icons.refresh_rounded,
        onPressed: () => _askRestart(),
        style: GirButtonStyle.leaf,
        compact: true,
        expand: true,
      ),
    );
    final next = Semantics(
      button: true,
      label: l.nextPuzzle,
      child: GirButton(
        label: '',
        icon: Icons.skip_next_rounded,
        onPressed: () => _askRestart(nextScene: true),
        compact: true,
        expand: wide,
      ),
    );
    final gap = context.s(6);
    final Widget buttons;
    if (wide) {
      final all = [if (widget.def.hasHint) hint, setup, restart, next];
      buttons = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < all.length; i += 2) ...[
            if (i > 0) SizedBox(height: gap),
            Row(
              children: [
                Expanded(child: all[i]),
                if (i + 1 < all.length) ...[
                  SizedBox(width: gap),
                  Expanded(child: all[i + 1]),
                ],
              ],
            ),
          ],
        ],
      );
    } else {
      buttons = Row(
        children: [
          if (widget.def.hasHint) ...[
            Expanded(child: hint),
            SizedBox(width: gap),
          ],
          Expanded(child: setup),
          SizedBox(width: gap),
          Expanded(child: restart),
          SizedBox(width: gap),
          next,
        ],
      );
    }
    return Padding(
      padding: wide
          ? EdgeInsets.zero
          : EdgeInsets.fromLTRB(context.s(12), 0, context.s(12), context.s(10)),
      child: ParchmentPanel(
        padding: EdgeInsets.symmetric(
          horizontal: context.s(8),
          vertical: context.s(8),
        ),
        radius: GirRadii.xl,
        child: buttons,
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.done, required this.total});
  final int done, total;
  @override
  Widget build(BuildContext context) {
    final f = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    return Row(
      children: [
        Expanded(
          child: Container(
            height: context.s(14),
            decoration: BoxDecoration(
              color: const Color(0x66000000),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Colors.white24),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: GirDurations.medium,
              curve: Curves.easeOutCubic,
              widthFactor: f,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [GirColors.leaf, GirColors.gold],
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: context.s(8)),
        Text(
          '$done/$total',
          style: TextStyle(
            fontSize: context.s(14),
            fontWeight: FontWeight.w700,
            color: GirColors.ivory,
          ),
        ),
      ],
    );
  }
}

class _HoldButton extends StatelessWidget {
  const _HoldButton({
    required this.label,
    required this.semantics,
    required this.icon,
    required this.onChanged,
    required this.enabled,
  });
  final String label;
  final String semantics;
  final IconData icon;
  final ValueChanged<bool> onChanged;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      child: Listener(
        onPointerDown: enabled ? (_) => onChanged(true) : null,
        onPointerUp: (_) => onChanged(false),
        onPointerCancel: (_) => onChanged(false),
        child: IgnorePointer(
          child: GirButton(
            label: label,
            icon: icon,
            onPressed: enabled ? () {} : null,
            compact: true,
            expand: true,
          ),
        ),
      ),
    );
  }
}

class _SetupDrawer extends StatefulWidget {
  const _SetupDrawer({
    required this.def,
    required this.wildlife,
    required this.difficulty,
    required this.sceneIndex,
    required this.pieces,
    required this.locale,
    required this.onClose,
    required this.onApply,
  });
  final GameDef def;
  final WildlifeData wildlife;
  final Difficulty difficulty;
  final int sceneIndex;
  final int? pieces;
  final Locale locale;
  final VoidCallback onClose;
  final void Function(Difficulty, int, int?) onApply;
  @override
  State<_SetupDrawer> createState() => _SetupDrawerState();
}

class _SetupDrawerState extends State<_SetupDrawer> {
  late Difficulty d = widget.difficulty;
  late int s = widget.sceneIndex;
  int? p;
  bool more = false;

  @override
  void initState() {
    super.initState();
    p = widget.pieces;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    // Landscape: paintings on the left, levels on the right, so the drawer
    // stays short enough for a wide, low screen.
    final wide = size.width > size.height * 1.05;
    final title = Row(
      children: [
        Expanded(
          child: Text(
            l.setup,
            style: TextStyle(
              fontSize: context.s(24),
              fontWeight: FontWeight.w700,
              color: GirColors.ivory,
            ),
          ),
        ),
        RoundIconButton(icon: Icons.close, onPressed: widget.onClose, size: 44),
      ],
    );
    // Only the paintings scroll; the levels and the Play button stay on
    // screen.
    final pictures = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _h(context, l.pickPicture),
        _PicturePicker(
          scenes: widget.wildlife.scenes,
          locale: widget.locale,
          selected: s,
          columns: 5,
          onPick: (i) => setState(() => s = i),
        ),
      ],
    );
    final levels = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _h(context, l.pickLevel),
        Wrap(
          spacing: context.s(6),
          runSpacing: context.s(6),
          children: [
            for (final lv in Difficulty.values)
              GirButton(
                label: widget.def.hasPieceCounts
                    ? '${lv.label(l)} · ${DifficultyRules.jigsawPieces(lv)}'
                    : lv.label(l),
                onPressed: () => setState(() {
                  d = lv;
                  p = null;
                }),
                style: (d == lv && p == null)
                    ? GirButtonStyle.gold
                    : GirButtonStyle.glass,
                compact: true,
              ),
          ],
        ),
        if (widget.def.hasPieceCounts) ...[
          SizedBox(height: context.s(6)),
          GestureDetector(
            onTap: () => setState(() => more = !more),
            child: Text(
              '${more ? '▾' : '▸'} ${l.morePieces}',
              style: TextStyle(
                fontSize: context.s(15),
                fontWeight: FontWeight.w700,
                color: GirColors.sandstone,
              ),
            ),
          ),
          if (more)
            Padding(
              padding: EdgeInsets.only(top: context.s(6)),
              child: Wrap(
                spacing: context.s(6),
                runSpacing: context.s(6),
                children: [
                  for (final sz in jigsawSizes)
                    GirButton(
                      label: '${sz.pieces}',
                      onPressed: () => setState(() => p = sz.pieces),
                      style: p == sz.pieces
                          ? GirButtonStyle.gold
                          : GirButtonStyle.glass,
                      compact: true,
                    ),
                ],
              ),
            ),
        ],
      ],
    );
    final apply = GirButton(
      label: l.apply,
      icon: Icons.play_arrow_rounded,
      onPressed: () => widget.onApply(d, s, p),
      expand: true,
    );
    final Widget body;
    if (wide) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          Flexible(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.def.usesPicture) ...[
                  Expanded(
                    flex: 1,
                    child: SingleChildScrollView(child: pictures),
                  ),
                  SizedBox(width: context.s(16)),
                ],
                Expanded(flex: 1, child: SingleChildScrollView(child: levels)),
              ],
            ),
          ),
          SizedBox(height: context.s(10)),
          apply,
        ],
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          if (widget.def.usesPicture)
            Flexible(child: SingleChildScrollView(child: pictures)),
          levels,
          SizedBox(height: context.s(14)),
          apply,
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        FrostedBackdrop(onTap: widget.onClose),
        Center(
          child: Padding(
            padding:
                EdgeInsets.all(context.s(16)) +
                EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            child: Material(
              type: MaterialType.transparency,
              child: FrostedPanel(
                maxWidth: wide ? 820 : 440,
                padding: EdgeInsets.all(context.s(16)),
                child: body,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _h(BuildContext context, String t) => Padding(
    padding: EdgeInsets.only(top: context.s(10), bottom: context.s(6)),
    child: Text(
      t,
      style: TextStyle(
        fontSize: context.s(16),
        fontWeight: FontWeight.w700,
        color: GirColors.sandstone,
      ),
    ),
  );
}

/// The paintings to choose from: thumbnails with their names, five to a row.
class _PicturePicker extends StatelessWidget {
  const _PicturePicker({
    required this.scenes,
    required this.locale,
    required this.selected,
    required this.onPick,
    this.columns = 5,
  });
  final List<Scene> scenes;
  final Locale locale;
  final int selected;
  final ValueChanged<int> onPick;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final gap = context.s(6);
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < scenes.length; i++)
              SizedBox(
                width: w,
                child: Semantics(
                  button: true,
                  selected: selected == i,
                  label: scenes[i].name.of(locale),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPick(i),
                    child: Column(
                      children: [
                        AspectRatio(
                          aspectRatio: 2 / 3,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                context.s(10),
                              ),
                              border: Border.all(
                                color: selected == i
                                    ? GirColors.gold
                                    : const Color(0x55FFF8E9),
                                width: context.s(selected == i ? 3 : 1.2),
                              ),
                              image: DecorationImage(
                                image: ResizeImage(
                                  AssetImage(scenes[i].asset),
                                  width: 240,
                                ),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: context.s(3)),
                        Text(
                          scenes[i].name.of(locale),
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: context.s(10.5),
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: selected == i
                                ? GirColors.gold
                                : GirColors.ivory,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
