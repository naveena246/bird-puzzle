import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../engines/image_puzzle/jigsaw_geometry.dart';
import '../../games/game_def.dart';
import '../../games/registry.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/art/painted.dart';
import '../../shared/widgets/brand_logo.dart';
import '../../shared/widgets/gir_button.dart';
import '../../shared/widgets/side_scroll.dart';
import '../../shared/widgets/surfaces.dart';
import '../settings/settings_sheet.dart';
import '../../shared/widgets/frosted.dart';
import 'game_faces.dart';
import 'hub_art.dart';

/// Game chooser: a coverflow slider of tall painted poster cards. The focused
/// card is full size; its title, how-to line and Play button sit directly
/// below it. Swipe, drag with a mouse, tap a side card, use the arrows, or
/// jump by category.
class HubScreen extends ConsumerStatefulWidget {
  const HubScreen({super.key, required this.onPlay, required this.onHome});
  final void Function(int id) onPlay;
  final VoidCallback onHome;

  @override
  ConsumerState<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends ConsumerState<HubScreen> {
  late final List<GameDef> _all = [
    for (final c in GameCategory.values)
      ...allGames.where((g) => g.category == c),
  ];
  GameCategory? _filter; // null = every game
  _HubView _view = _HubView.deck;

  /// The games currently shown, after the category filter.
  List<GameDef> get _games => _filter == null
      ? _all
      : _all.where((g) => g.category == _filter).toList();

  late PageController _pc = _makePc(0);
  late ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // Coming back from a game: same filter, view and position as before.
    final m = ref.read(hubMemoryProvider);
    _filter = m.filter == null ? null : GameCategory.values[m.filter!];
    _view = _HubView.values[m.view];
    final last = (_games.length - 1).clamp(0, 999);
    final page = m.page.clamp(0, last);
    _page = page.toDouble();
    _pc = _makePc(page);
    _scroll = ScrollController(initialScrollOffset: m.scroll);
  }

  /// A fresh list / tile scroll position starting at the top.
  void _resetScroll() {
    final old = _scroll;
    _scroll = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  /// Each page is this fraction of the width; cards are wider, so they overlap.
  static const _fraction = .36;
  double _page = 0;

  PageController _makePc(int initial) =>
      PageController(viewportFraction: _fraction, initialPage: initial)
        ..addListener(_onPage);

  void _onPage() {
    final p = _pc.page ?? 0;
    if (p != _page) setState(() => _page = p);
  }

  String _catName(AppLocalizations l, GameCategory c) => switch (c) {
    GameCategory.picture => l.catPicture,
    GameCategory.wildlife => l.catWildlife,
    GameCategory.creative => l.catCreative,
  };

  void _setFilter(GameCategory? c) {
    if (c == _filter) return;
    ref.read(audioProvider).play(Sfx.click);
    setState(() {
      _filter = c;
      _page = 0;
      _resetScroll();
    });
    if (_pc.hasClients) _pc.jumpToPage(0);
  }

  void _setView(_HubView v) {
    if (v == _view) return;
    ref.read(audioProvider).play(Sfx.click);
    if (v == _HubView.deck) {
      // The pager was unmounted in the other views; start it where we were.
      _pc.dispose();
      _pc = _makePc(_index);
    }
    setState(() {
      _view = v;
      _resetScroll();
    });
  }

  Future<void> _openFilter(AppLocalizations l) {
    ref.read(audioProvider).play(Sfx.click);
    return showFrosted<void>(
      context,
      builder: (ctx) {
        void pick(GameCategory? c) {
          Navigator.of(ctx).pop();
          _setFilter(c);
        }

        return FrostedPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.filterTitle,
                      style: TextStyle(
                        fontSize: ctx.s(24),
                        fontWeight: FontWeight.w700,
                        color: GirColors.ivory,
                      ),
                    ),
                  ),
                  RoundIconButton(
                    icon: Icons.close,
                    size: 44,
                    tooltip: l.close,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              SizedBox(height: ctx.s(12)),
              _FilterRow(
                label: l.allGames,
                count: _all.length,
                selected: _filter == null,
                onTap: () => pick(null),
              ),
              for (final c in GameCategory.values)
                _FilterRow(
                  label: _catName(l, c),
                  count: _all.where((g) => g.category == c).length,
                  selected: _filter == c,
                  onTap: () => pick(c),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Filter icon on the left, view switch (card / list / tiles) on the right.
  Widget _toolbar(AppLocalizations l) {
    final gutter = context.s(16);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, context.s(2), gutter, context.s(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ToolButton(
                icon: Icons.filter_list_rounded,
                label: l.filterTitle,
                active: _filter != null,
                onTap: () => _openFilter(l),
              ),
              const Spacer(),
              _ViewSwitch(
                view: _view,
                onChanged: _setView,
                deckLabel: l.viewDeck,
                listLabel: l.viewList,
                tileLabel: l.viewTile,
              ),
            ],
          ),
          // The active filter on its own line, so its whole name fits.
          AnimatedSize(
            duration: GirDurations.medium,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: _filter == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: EdgeInsets.only(top: context.s(4)),
                    child: _FilterTag(
                      label: _catName(l, _filter!),
                      onClear: () => _setFilter(null),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _scrolling(Widget child) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(
      scrollbars: false,
      dragDevices: {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
      },
    ),
    child: child,
  );

  EdgeInsets get _listPadding => EdgeInsets.fromLTRB(
    context.s(16),
    context.s(6),
    context.s(16),
    context.s(24) + MediaQuery.paddingOf(context).bottom,
  );

  Widget _listView(AppLocalizations l) {
    final games = _games;
    return _scrolling(
      ListView.separated(
        controller: _scroll,
        padding: _listPadding,
        itemCount: games.length,
        separatorBuilder: (_, _) => SizedBox(height: context.s(10)),
        itemBuilder: (_, i) => _GameRow(
          game: games[i],
          title: games[i].title(l),
          how: games[i].how(l),
          onTap: () => _play(games[i]),
        ),
      ),
    );
  }

  Widget _tileView(AppLocalizations l) {
    final games = _games;
    return _scrolling(
      GridView.builder(
        controller: _scroll,
        padding: _listPadding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          // Two across on a portrait kiosk, more on a landscape one.
          crossAxisCount: (MediaQuery.sizeOf(context).width / context.s(170))
              .floor()
              .clamp(2, 6),
          mainAxisSpacing: context.s(14),
          crossAxisSpacing: context.s(14),
          childAspectRatio: .64,
        ),
        itemCount: games.length,
        itemBuilder: (_, i) => _GameTile(
          game: games[i],
          title: games[i].title(l),
          onTap: () => _play(games[i]),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pc.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int get _index => _page.round().clamp(0, _games.length - 1);

  void _go(int i) {
    ref.read(audioProvider).play(Sfx.click);
    _pc.animateToPage(
      i.clamp(0, _games.length - 1),
      duration: GirDurations.slow,
      curve: Curves.easeOutCubic,
    );
  }

  void _play(GameDef g) {
    ref.read(audioProvider).play(Sfx.click);
    final m = ref.read(hubMemoryProvider);
    m.filter = _filter?.index;
    m.view = _view.index;
    m.page = _index;
    m.scroll = _scroll.positions.isEmpty ? 0 : _scroll.positions.last.pixels;
    widget.onPlay(g.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = _games[_index];
    final gutter = context.s(16);
    final size = MediaQuery.sizeOf(context);
    // Landscape kiosk: the cards fill the left, the controls sit on the right.
    final wide = size.width > size.height * 1.05;
    final isDeck = _view == _HubView.deck;
    final Widget header = Padding(
      padding: EdgeInsets.fromLTRB(gutter, context.s(8), gutter, context.s(4)),
      child: Row(
        children: [
          RoundIconButton(
            icon: Icons.home_rounded,
            onPressed: widget.onHome,
            tooltip: l.home,
          ),
          SizedBox(width: context.s(10)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: WoodSign(text: l.chooseGame, fontSize: 22, maxLines: 1),
            ),
          ),
          SizedBox(width: context.s(10)),
          // The logo is the Settings button.
          BrandLogo(
            onTap: () => showSettingsSheet(context),
            semanticLabel: l.settings,
          ),
        ],
      ),
    );
    final Widget deck = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.stylus,
        },
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final pageW = c.maxWidth * _fraction;
          final maxH = c.maxHeight - context.s(24);
          final cw = math.min(pageW / .56, maxH * 2 / 3);
          final ch = cw * 1.5;
          Rect rectOf(int i) {
            final d = i - _page;
            final s = (1 - .12 * d.abs()).clamp(.64, 1.0);
            return Rect.fromCenter(
              center: Offset(c.maxWidth / 2 + d * pageW, c.maxHeight / 2),
              width: cw * s,
              height: ch * s,
            );
          }

          // Farthest first, so the focused card paints last (top).
          final shown = [
            for (var i = 0; i < _games.length; i++)
              if ((i - _page).abs() <= 3) i,
          ]..sort((a, b) => (b - _page).abs().compareTo((a - _page).abs()));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (t) {
              // Topmost card under the finger wins.
              for (final i in shown.reversed) {
                if (rectOf(i).contains(t.localPosition)) {
                  i == _index ? _play(_games[i]) : _go(i);
                  return;
                }
              }
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Soft green glow behind the deck, for depth.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: .72,
                          colors: [
                            const Color(0x663C7A52),
                            const Color(0x223C7A52),
                            const Color(0x003C7A52),
                          ],
                          stops: const [0, .55, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                // Invisible pager: provides swipe/drag + snapping.
                Positioned.fill(
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: _games.length,
                    itemBuilder: (_, _) => const SizedBox.expand(),
                  ),
                ),
                IgnorePointer(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final i in shown)
                        Positioned.fromRect(
                          rect: rectOf(i),
                          child: _DeckCard(
                            game: _games[i],
                            number: i + 1,
                            ribbon: l.comingSoon,
                            focus: (1 - (i - _page).abs()).clamp(0.0, 1.0),
                            shade: ((i - _page).abs() * .2).clamp(0.0, .55),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const ForestBackdrop(imageOpacity: .45),
        // Darken toward the bottom so the text stays readable.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x22000000), Color(0x99081510)],
            ),
          ),
        ),
        SafeArea(
          child: wide && isDeck
              ? _wideDeck(l, current, header, deck, size.width)
              : Column(
                  children: [
                    // Header: home, title, settings.
                    header,
                    _toolbar(l),
                    // Overlapping deck: no gaps, centre card on top.
                    if (isDeck) ...[
                      Expanded(child: deck),
                      // Title and how-to line for the focused card, between arrows.
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          0,
                          gutter,
                          context.s(8),
                        ),
                        child: Row(
                          children: [
                            _Arrow(
                              icon: Icons.chevron_left_rounded,
                              enabled: _index > 0,
                              onTap: () => _go(_index - 1),
                            ),
                            Expanded(
                              child: SizedBox(
                                height: context.s(106),
                                child: AnimatedSwitcher(
                                  duration: GirDurations.medium,
                                  child: Column(
                                    key: ValueKey(current.id),
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        current.title(l),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: context.s(28),
                                          fontWeight: FontWeight.w700,
                                          color: GirColors.ivory,
                                          height: 1.1,
                                        ),
                                      ),
                                      SizedBox(height: context.s(4)),
                                      Text(
                                        current.how(l),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: context.s(15),
                                          color: GirColors.sandstone,
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            _Arrow(
                              icon: Icons.chevron_right_rounded,
                              enabled: _index < _games.length - 1,
                              onTap: () => _go(_index + 1),
                            ),
                          ],
                        ),
                      ),
                      // Play (gold) or Coming soon (brown).
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          context.s(20),
                          0,
                          context.s(20),
                          context.s(8),
                        ),
                        child: GirButton(
                          label: current.needsArt ? l.comingSoon : l.playNow,
                          icon: current.needsArt
                              ? Icons.hourglass_empty_rounded
                              : Icons.play_arrow_rounded,
                          style: current.needsArt
                              ? GirButtonStyle.wood
                              : GirButtonStyle.gold,
                          onPressed: () => _play(current),
                          expand: true,
                        ),
                      ),
                      _Dots(count: _games.length, page: _page),
                      SizedBox(height: context.s(12)),
                    ] else
                      Expanded(
                        child: _view == _HubView.list
                            ? _listView(l)
                            : _tileView(l),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  /// The deck on a landscape screen: cards on the left, and on the right the
  /// header, filter, the focused game's name and how to play it, and Play.
  Widget _wideDeck(
    AppLocalizations l,
    GameDef current,
    Widget header,
    Widget deck,
    double width,
  ) {
    final gutter = context.s(16);
    final panelW = (width * .38).clamp(context.s(250), context.s(440));
    return Row(
      children: [
        // Clipped, so the side cards never slide under the panel.
        Expanded(child: ClipRect(child: deck)),
        SizedBox(
          width: panelW,
          child: SideScroll(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                header,
                _toolbar(l),
                SizedBox(height: context.s(8)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: gutter),
                  child: AnimatedSwitcher(
                    duration: GirDurations.medium,
                    child: Column(
                      key: ValueKey(current.id),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          current.title(l),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: context.s(24),
                            fontWeight: FontWeight.w700,
                            color: GirColors.ivory,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: context.s(4)),
                        Text(
                          current.how(l),
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: context.s(14),
                            color: GirColors.sandstone,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: context.s(10)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: gutter),
                  child: Row(
                    children: [
                      _Arrow(
                        icon: Icons.chevron_left_rounded,
                        enabled: _index > 0,
                        onTap: () => _go(_index - 1),
                      ),
                      SizedBox(width: context.s(6)),
                      Expanded(
                        child: GirButton(
                          label: current.needsArt ? l.comingSoon : l.playNow,
                          icon: current.needsArt
                              ? Icons.hourglass_empty_rounded
                              : Icons.play_arrow_rounded,
                          style: current.needsArt
                              ? GirButtonStyle.wood
                              : GirButtonStyle.gold,
                          onPressed: () => _play(current),
                          expand: true,
                        ),
                      ),
                      SizedBox(width: context.s(6)),
                      _Arrow(
                        icon: Icons.chevron_right_rounded,
                        enabled: _index < _games.length - 1,
                        onTap: () => _go(_index + 1),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: context.s(10)),
                _Dots(count: _games.length, page: _page),
                SizedBox(height: context.s(8)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One poster in the deck. [shade] darkens cards the further they are from the
/// centre (opaque, so overlapping cards never show through each other).
class _DeckCard extends StatelessWidget {
  const _DeckCard({
    required this.game,
    required this.number,
    required this.ribbon,
    required this.shade,
    required this.focus,
  });
  final GameDef game;
  final int number;
  final String ribbon;
  final double shade;

  /// 1 for the centred card, fading to 0 one card away. Drives the glow.
  final double focus;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _face(
        game.id,
        shadows: [
          // Green halo: strong on the focused card, faint on its neighbours.
          BoxShadow(
            color: Color.fromRGBO(60, 122, 82, .3 + .55 * focus),
            blurRadius: 26 + 30 * focus,
            spreadRadius: 1 + 5 * focus,
          ),
          const BoxShadow(
            color: Color(0x66000000),
            blurRadius: 22,
            offset: Offset(0, 14),
          ),
        ],
      ),
      if (shade > 0)
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.fromRGBO(8, 21, 16, shade),
                borderRadius: BorderRadius.circular(23),
              ),
            ),
          ),
        ),
      if (game.needsArt)
        Positioned(
          top: context.s(16),
          right: context.s(12),
          child: _Ribbon(text: ribbon),
        ),
      Positioned(
        left: context.s(14),
        bottom: context.s(14),
        child: _Number(n: number),
      ),
    ],
  );
}

/// Jigsaw cut lines drawn over the painting on card 1, using the same piece
/// geometry as the Classic Jigsaw game. The painting itself is untouched.
class _JigsawMarks extends CustomPainter {
  const _JigsawMarks();

  @override
  void paint(Canvas canvas, Size size) {
    final geo = JigsawGeometry(
      rows: 4,
      cols: 3,
      cellW: size.width / 3,
      cellH: size.height / 4,
      seed: 7,
    );
    final dark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0x66203018);
    final light = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xCCFFF8E9);
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 3; c++) {
        final p = geo.piecePath(r, c);
        canvas.drawPath(p, dark);
        canvas.drawPath(p, light);
      }
    }
  }

  @override
  bool shouldRepaint(_JigsawMarks old) => false;
}

/// Card 1 is the bundled lion painting (the deck draws jigsaw marks over it);
/// every other game has a face built from the artist's paintings.
Widget _face(int id, {required List<BoxShadow> shadows}) => FittedBox(
  fit: BoxFit.contain,
  child: SizedBox(
    width: 240,
    height: 360,
    child: id == 1
        ? Stack(
            fit: StackFit.expand,
            children: [
              PaintedPoster(crop: posterCrop(id), shadows: shadows),
              const Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(5),
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(23)),
                    child: CustomPaint(painter: _JigsawMarks()),
                  ),
                ),
              ),
            ],
          )
        : GameFace(gameId: id, shadows: shadows),
  ),
);

/// Previous / next arrow; dimmed and inert at either end of the slider.
class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: enabled ? 1 : .3,
    duration: GirDurations.fast,
    child: IgnorePointer(
      ignoring: !enabled,
      child: RoundIconButton(icon: icon, onPressed: onTap, tooltip: ''),
    ),
  );
}

enum _HubView { deck, list, tile }

const _glass = Color(0x8A101C15);
const _glassEdge = Color(0x4DFFF8E9);

/// Frosted glass: the background behind it is blurred, with a pale haze and
/// a hairline edge, so it reads as a pane of glass rather than a tint.
class _FrostedBox extends StatelessWidget {
  const _FrostedBox({required this.child, this.radius = 22, this.padding});
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(context.s(radius));
    // Frosted look without a live blur: the forest behind is already soft, and
    // a blur per list row / tile was the single biggest drawing cost on the
    // chooser (every frame of scrolling missed its deadline).
    // The tint is its own layer: a decoration with a gradient ignores `color`.
    return DecoratedBox(
      decoration: BoxDecoration(color: _glass, borderRadius: r),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x38FFFFFF), Color(0x0DFFFFFF)],
          ),
          borderRadius: r,
          border: Border.all(color: _glassEdge, width: context.s(1.2)),
        ),
        child: padding == null
            ? child
            : Padding(padding: padding!, child: child),
      ),
    );
  }
}

/// Square glass icon button (gold when active).
class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: context.s(56),
        height: context.s(56),
        child: Center(
          child: SizedBox(
            width: context.s(46),
            height: context.s(46),
            child: active
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: GirColors.gold,
                      borderRadius: BorderRadius.circular(context.s(14)),
                    ),
                    child: Icon(
                      icon,
                      color: GirColors.earthDark,
                      size: context.s(24),
                    ),
                  )
                : _FrostedBox(
                    radius: 14,
                    child: Center(
                      child: Icon(
                        icon,
                        color: GirColors.ivory,
                        size: context.s(24),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}

/// The three view icons: card deck, list, and tiles (four squares).
class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({
    required this.view,
    required this.onChanged,
    required this.deckLabel,
    required this.listLabel,
    required this.tileLabel,
  });
  final _HubView view;
  final ValueChanged<_HubView> onChanged;
  final String deckLabel, listLabel, tileLabel;

  @override
  Widget build(BuildContext context) {
    Widget seg(_HubView v, IconData icon, String label) {
      final on = view == v;
      return Semantics(
        button: true,
        selected: on,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(v),
          child: AnimatedContainer(
            duration: GirDurations.fast,
            width: context.s(48),
            height: context.s(46),
            decoration: BoxDecoration(
              color: on ? GirColors.gold : Colors.transparent,
              borderRadius: BorderRadius.circular(context.s(13)),
            ),
            child: Icon(
              icon,
              color: on ? GirColors.earthDark : GirColors.ivory,
              size: context.s(24),
            ),
          ),
        ),
      );
    }

    return _FrostedBox(
      radius: 16,
      padding: EdgeInsets.all(context.s(3)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          seg(_HubView.deck, Icons.view_carousel_rounded, deckLabel),
          seg(_HubView.list, Icons.view_list_rounded, listLabel),
          seg(_HubView.tile, Icons.grid_view_rounded, tileLabel),
        ],
      ),
    );
  }
}

/// The active filter, with a cross to clear it.
class _FilterTag extends StatelessWidget {
  const _FilterTag({required this.label, required this.onClear});
  final String label;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onClear,
    child: Container(
      height: context.s(40),
      padding: EdgeInsets.only(left: context.s(14), right: context.s(8)),
      decoration: BoxDecoration(
        color: const Color(0x33E8B653),
        borderRadius: BorderRadius.circular(GirRadii.pill),
        border: Border.all(color: GirColors.gold, width: context.s(1.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: context.s(14),
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: GirColors.gold,
              ),
            ),
          ),
          SizedBox(width: context.s(6)),
          Icon(Icons.close_rounded, size: context.s(18), color: GirColors.gold),
        ],
      ),
    ),
  );
}

/// One choice in the filter popup.
class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: context.s(8)),
    child: Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: context.s(56),
          padding: EdgeInsets.symmetric(horizontal: context.s(16)),
          decoration: BoxDecoration(
            color: selected ? const Color(0x33E8B653) : const Color(0x12FFFFFF),
            borderRadius: BorderRadius.circular(context.s(16)),
            border: Border.all(
              color: selected ? GirColors.gold : const Color(0x33FFF8E9),
              width: context.s(selected ? 1.6 : 1.2),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: context.s(17),
                    fontWeight: FontWeight.w700,
                    color: GirColors.ivory,
                  ),
                ),
              ),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: context.s(15),
                  color: GirColors.sandstone,
                ),
              ),
              SizedBox(width: context.s(10)),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? GirColors.gold : const Color(0x99FFF8E9),
                size: context.s(24),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Presses in slightly while touched.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _set(true),
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    onTap: widget.onTap,
    child: AnimatedScale(
      scale: _down ? .97 : 1,
      duration: GirDurations.fast,
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

const _faceShadow = [
  BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 4)),
];

/// List view: small card, title, how-to line and a play mark.
class _GameRow extends StatelessWidget {
  const _GameRow({
    required this.game,
    required this.title,
    required this.how,
    required this.onTap,
  });
  final GameDef game;
  final String title, how;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: title,
    child: _Pressable(
      onTap: onTap,
      child: _FrostedBox(
        padding: EdgeInsets.all(context.s(10)),
        child: Row(
          children: [
            SizedBox(
              width: context.s(66),
              height: context.s(99),
              child: _face(game.id, shadows: _faceShadow),
            ),
            SizedBox(width: context.s(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: context.s(18),
                      fontWeight: FontWeight.w700,
                      color: GirColors.ivory,
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: context.s(4)),
                  Text(
                    how,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: context.s(13.5),
                      height: 1.2,
                      color: GirColors.sandstone,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: context.s(8)),
            Icon(
              Icons.play_circle_fill_rounded,
              color: GirColors.gold,
              size: context.s(42),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Tile view: a card with its title underneath.
class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.game,
    required this.title,
    required this.onTap,
  });
  final GameDef game;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: title,
    child: _Pressable(
      onTap: onTap,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: _face(game.id, shadows: _faceShadow),
              ),
            ),
          ),
          SizedBox(height: context.s(8)),
          Text(
            title,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: context.s(15),
              fontWeight: FontWeight.w700,
              color: GirColors.ivory,
              height: 1.15,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Ribbon extends StatelessWidget {
  const _Ribbon({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GirColors.terracotta,
      borderRadius: BorderRadius.circular(GirRadii.pill),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.s(12),
        vertical: context.s(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.s(13),
          fontWeight: FontWeight.w700,
          color: GirColors.ivory,
        ),
      ),
    ),
  );
}

/// Small blurred pill carrying the game number.
class _Number extends StatelessWidget {
  const _Number({required this.n});
  final int n;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0x99173126),
      borderRadius: BorderRadius.circular(GirRadii.pill),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.s(12),
        vertical: context.s(4),
      ),
      child: Text(
        '$n',
        style: TextStyle(
          fontSize: context.s(16),
          fontWeight: FontWeight.w700,
          color: GirColors.ivory,
        ),
      ),
    ),
  );
}

/// Active dot is wide and gold; the rest are small and translucent.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.page});
  final int count;
  final double page;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        Container(
          margin: EdgeInsets.symmetric(horizontal: context.s(3)),
          width: context.s((1 - (i - page).abs().clamp(0, 1)) * 14 + 6),
          height: context.s(6),
          decoration: BoxDecoration(
            color: Color.lerp(
              const Color(0x55FFF8E9),
              GirColors.gold,
              1 - (i - page).abs().clamp(0, 1),
            ),
            borderRadius: BorderRadius.circular(GirRadii.pill),
          ),
        ),
    ],
  );
}
