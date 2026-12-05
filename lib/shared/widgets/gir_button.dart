import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';

/// gold: primary action. leaf: positive. wood: solid brown secondary.
/// parchment: light, for use on paper panels. glass: translucent, for use
/// directly over the painted backdrop.
enum GirButtonStyle { gold, leaf, wood, parchment, glass }

/// Flat, quiet button: solid colour, small radius, one soft shadow. Feedback
/// on touch is a quick press-in scale. Big kiosk touch target.
class GirButton extends StatefulWidget {
  const GirButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = GirButtonStyle.gold,
    this.compact = false,
    this.expand = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GirButtonStyle style;
  final bool compact;
  final bool expand;

  @override
  State<GirButton> createState() => _GirButtonState();
}

class _GirButtonState extends State<GirButton> {
  bool _down = false;

  // (background, text colour, border)
  (Color, Color, Color) get _colors => switch (widget.style) {
    GirButtonStyle.gold => (
      GirColors.gold,
      GirColors.earthDark,
      Colors.transparent,
    ),
    GirButtonStyle.leaf => (
      GirColors.leafDeep,
      GirColors.ivory,
      Colors.transparent,
    ),
    GirButtonStyle.wood => (
      const Color(0xFF7A5232),
      GirColors.ivory,
      Colors.transparent,
    ),
    GirButtonStyle.parchment => (
      GirColors.parchment,
      GirColors.earth,
      GirColors.sandstone,
    ),
    GirButtonStyle.glass => (
      const Color(0x66101C15),
      GirColors.ivory,
      const Color(0x40FFF8E9),
    ),
  };

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = _colors;
    final enabled = widget.onPressed != null;
    final h = context.s(widget.compact ? 50 : 60);
    final glass = widget.style == GirButtonStyle.glass;
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _down ? .97 : 1,
          duration: GirDurations.fast,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: GirDurations.fast,
            height: h,
            constraints: BoxConstraints(
              minWidth: context.s(widget.compact ? 56 : 120),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: context.s(widget.compact ? 16 : 24),
            ),
            decoration: BoxDecoration(
              color: _down ? Color.lerp(bg, Colors.black, .12) : bg,
              borderRadius: BorderRadius.circular(context.s(14)),
              border: Border.all(color: border, width: context.s(1.2)),
              boxShadow: glass || _down
                  ? null
                  : const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
            ),
            child: Row(
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(
                    widget.icon,
                    color: fg,
                    size: context.s(widget.compact ? 22 : 26),
                  ),
                  if (widget.label.isNotEmpty) SizedBox(width: context.s(10)),
                ],
                if (widget.label.isNotEmpty)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: context.s(widget.compact ? 16 : 20),
                          fontWeight: FontWeight.w700,
                          color: fg,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round translucent icon button for header controls. The touch area is never
/// smaller than 56 logical px even when the visible disc is smaller.
class RoundIconButton extends StatefulWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 50,
  });
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final double size;

  @override
  State<RoundIconButton> createState() => _RoundIconButtonState();
}

class _RoundIconButtonState extends State<RoundIconButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final d = context.s(widget.size);
    final hit = d > context.s(56) ? d : context.s(56);
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: GestureDetector(
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onPressed,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: hit,
          height: hit,
          child: Center(
            child: AnimatedScale(
              scale: _down ? .92 : 1,
              duration: GirDurations.fast,
              curve: Curves.easeOut,
              child: Container(
                width: d,
                height: d,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _down
                      ? const Color(0xAA101C15)
                      : const Color(0x80101C15),
                  border: Border.all(
                    color: const Color(0x55FFF8E9),
                    width: context.s(1.2),
                  ),
                ),
                child: Icon(widget.icon, color: GirColors.ivory, size: d * .5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
