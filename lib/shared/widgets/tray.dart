import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../l10n/gen/app_localizations.dart';
import 'gir_button.dart';
import 'surfaces.dart';

/// Remembers where each tray slot is, so a dropped-wrong piece can fly back to
/// its slot.
class TrayController {
  final _keys = <Object, GlobalKey>{};
  GlobalKey keyFor(Object id) => _keys.putIfAbsent(id, GlobalKey.new);

  Offset? centerOf(Object id) {
    final ctx = _keys[id]?.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  void forget(Object id) => _keys.remove(id);
}

/// Paginated piece tray. Pagination (not scrolling) keeps drags from fighting
/// scroll gestures and keeps 40–48 piece puzzles responsive: only one page of
/// slots is ever built.
class PagedTray extends StatefulWidget {
  const PagedTray({
    super.key,
    required this.items,
    required this.controller,
    required this.slotBuilder,
    this.rows = 2,
    this.minSlot = 64,
    this.pageLabel,
    this.vertical = false,
  });
  final List<Object> items;
  final TrayController controller;
  final Widget Function(BuildContext context, Object id, double slot)
  slotBuilder;
  final int rows;
  final double minSlot;
  final String? pageLabel;

  /// A tall, narrow tray (beside the board on a landscape screen): pieces fill
  /// a few columns, and the page arrows sit under them instead of at the sides.
  /// [rows] is ignored; it follows from the height.
  final bool vertical;

  @override
  State<PagedTray> createState() => _PagedTrayState();
}

class _PagedTrayState extends State<PagedTray> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const TrayDone();
    final gap = context.s(6);
    final arrow = context.s(44);
    if (widget.vertical) return _verticalTray(context, gap, arrow);
    return LayoutBuilder(
      builder: (context, c) {
        final availW = c.maxWidth - arrow * 2 - gap * 2;
        final slotByH = (c.maxHeight - gap * (widget.rows - 1)) / widget.rows;
        var slot = slotByH.clamp(
          context.s(widget.minSlot) * .6,
          context.s(160),
        );
        var cols = ((availW + gap) / (slot + gap)).floor().clamp(1, 20);
        slot = ((availW - gap * (cols - 1)) / cols).clamp(0.0, slotByH);
        final perPage = cols * widget.rows;
        final pages = (widget.items.length / perPage).ceil().clamp(1, 999);
        if (_page >= pages) _page = pages - 1;
        final start = _page * perPage;
        final slice = widget.items.skip(start).take(perPage).toList();
        return Row(
          children: [
            SizedBox(
              width: arrow,
              child: pages > 1
                  ? _Arrow(
                      icon: Icons.chevron_left,
                      enabled: _page > 0,
                      onTap: () => setState(() => _page--),
                    )
                  : null,
            ),
            SizedBox(width: gap),
            Expanded(
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final id in slice)
                      SizedBox(
                        key: widget.controller.keyFor(id),
                        width: slot,
                        height: slot,
                        child: widget.slotBuilder(context, id, slot),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(width: gap),
            SizedBox(
              width: arrow,
              child: pages > 1
                  ? _Arrow(
                      icon: Icons.chevron_right,
                      enabled: _page < pages - 1,
                      onTap: () => setState(() => _page++),
                      badge: '${_page + 1}/$pages',
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }

  /// Tall tray: columns of slots, page arrows in a bar underneath.
  Widget _verticalTray(BuildContext context, double gap, double arrow) {
    return LayoutBuilder(
      builder: (context, c) {
        final n = widget.items.length;
        // About 80 units a slot, at least two to a row.
        final cols = ((c.maxWidth + gap) / (context.s(80) + gap)).round().clamp(
          2,
          6,
        );
        final slot = ((c.maxWidth - gap * (cols - 1)) / cols).clamp(
          0.0,
          context.s(150),
        );
        int rowsFor(double h) =>
            ((h + gap) / (slot + gap)).floor().clamp(1, 99);
        var rows = rowsFor(c.maxHeight);
        var pages = (n / (cols * rows)).ceil().clamp(1, 999);
        if (pages > 1) {
          // Keep room for the arrow bar.
          rows = rowsFor(c.maxHeight - arrow - gap);
          pages = (n / (cols * rows)).ceil().clamp(1, 999);
        }
        final perPage = cols * rows;
        if (_page >= pages) _page = pages - 1;
        final slice = widget.items.skip(_page * perPage).take(perPage).toList();
        return Column(
          children: [
            Expanded(
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final id in slice)
                      SizedBox(
                        key: widget.controller.keyFor(id),
                        width: slot,
                        height: slot,
                        child: widget.slotBuilder(context, id, slot),
                      ),
                  ],
                ),
              ),
            ),
            if (pages > 1) ...[
              SizedBox(height: gap),
              SizedBox(
                height: arrow,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: _page > 0 ? 1 : .35,
                      child: RoundIconButton(
                        icon: Icons.chevron_left,
                        onPressed: _page > 0
                            ? () => setState(() => _page--)
                            : () {},
                        size: 40,
                      ),
                    ),
                    SizedBox(width: context.s(10)),
                    Text(
                      '${_page + 1}/$pages',
                      style: TextStyle(
                        fontSize: context.s(13),
                        color: GirColors.earth,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: context.s(10)),
                    Opacity(
                      opacity: _page < pages - 1 ? 1 : .35,
                      child: RoundIconButton(
                        icon: Icons.chevron_right,
                        onPressed: _page < pages - 1
                            ? () => setState(() => _page++)
                            : () {},
                        size: 40,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.badge,
  });
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final String? badge;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Opacity(
          opacity: enabled ? 1 : .35,
          child: RoundIconButton(
            icon: icon,
            onPressed: enabled ? onTap : () {},
            size: 40,
          ),
        ),
        if (badge != null)
          Padding(
            padding: EdgeInsets.only(top: context.s(2)),
            child: Text(
              badge!,
              style: TextStyle(
                fontSize: context.s(11),
                color: GirColors.earth,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

/// What the tray shows once every piece has been placed: the bar keeps its
/// full size and says so, instead of collapsing to an empty strip.
class TrayDone extends StatelessWidget {
  const TrayDone({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: GirColors.leaf,
              size: context.s(34),
            ),
            SizedBox(width: context.s(10)),
            Text(
              l.allDone,
              style: TextStyle(
                fontSize: context.s(26),
                fontWeight: FontWeight.w800,
                color: GirColors.deepForest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Recessed tray surface.
class TrayPanel extends StatelessWidget {
  const TrayPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return ParchmentPanel(
      color: const Color(0xFFE8D6AE),
      padding: EdgeInsets.symmetric(
        horizontal: context.s(6),
        vertical: context.s(8),
      ),
      radius: GirRadii.md,
      child: child,
    );
  }
}
