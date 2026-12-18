import 'package:material_ui/material_ui.dart';

import '../../core/utilities/scale.dart';

/// Where a game puts its piece tray, and how much room that leaves for the
/// board.
///
/// On a tall (portrait) screen the tray is a strip under the board. On a wide
/// (landscape) screen it is a column beside the board, so the board keeps the
/// full height of the screen instead of being squeezed by a strip.
///
/// Every game that has a board and a tray uses this, so both kiosks (one
/// portrait, one landscape) behave the same way.
class TraySplit {
  const TraySplit._({
    required this.side,
    required this.tray,
    required this.availW,
    required this.availH,
    required this.pad,
  });

  /// True when the tray sits beside the board (landscape).
  final bool side;

  /// The tray's height (under the board) or width (beside it).
  final double tray;

  /// The room left for the board, padding already taken off.
  final double availW, availH;

  /// Outer padding and the gap between board and tray.
  final double pad;

  /// [frac], [minH] and [maxH] size the strip in portrait, as a share of the
  /// height and in unscaled units. [extraH] is height the game needs above its
  /// board (a name sign, say) that [BoardTray.header] will fill.
  factory TraySplit.of(
    BuildContext context,
    BoxConstraints c, {
    double frac = .24,
    double minH = 110,
    double maxH = 360,
    double extraH = 0,
  }) {
    final pad = context.s(8);
    final wide = c.maxWidth > c.maxHeight * 1.05;
    if (wide) {
      final trayW = (c.maxWidth * .36).clamp(context.s(170), context.s(460));
      return TraySplit._(
        side: true,
        tray: trayW,
        availW: c.maxWidth - trayW - pad * 3,
        availH: c.maxHeight - extraH - pad * 2,
        pad: pad,
      );
    }
    final trayH = (c.maxHeight * frac).clamp(context.s(minH), context.s(maxH));
    return TraySplit._(
      side: false,
      tray: trayH,
      availW: c.maxWidth - pad * 2,
      availH: c.maxHeight - trayH - extraH - pad * 3,
      pad: pad,
    );
  }

  /// Rows a horizontal tray strip shows (a taller strip shows two).
  int rows(BuildContext context, {double twoRowsFrom = 200}) =>
      tray > context.s(twoRowsFrom) ? 2 : 1;
}

/// Lays out a game's [board] and its [tray] as [split] says. [header] (if any)
/// sits above the board and must be [headerH] tall.
class BoardTray extends StatelessWidget {
  const BoardTray({
    super.key,
    required this.split,
    required this.board,
    required this.tray,
    this.header,
  });
  final TraySplit split;
  final Widget board;
  final Widget tray;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final pad = split.pad;
    final boardArea = Column(
      children: [
        ?header,
        if (header != null) SizedBox(height: pad),
        Expanded(child: Center(child: board)),
      ],
    );
    return Padding(
      padding: EdgeInsets.all(pad),
      child: split.side
          ? Row(
              children: [
                Expanded(child: boardArea),
                SizedBox(width: pad),
                SizedBox(width: split.tray, child: tray),
              ],
            )
          : Column(
              children: [
                Expanded(child: boardArea),
                SizedBox(height: pad),
                SizedBox(height: split.tray, child: tray),
              ],
            ),
    );
  }
}
