import 'package:material_ui/material_ui.dart';

import '../../core/utilities/scale.dart';

/// The Gujarat Tourism logo, for the top right corner of every screen.
///
/// The logo artwork is on a white background with black lettering, so it sits
/// on a small white rounded badge: it stays readable over the dark forest.
///
/// With [onTap] the logo is also a button (on the chooser and in the games it
/// opens Settings); [semanticLabel] then names what it does.
class BrandLogo extends StatefulWidget {
  const BrandLogo({
    super.key,
    this.size = 52,
    this.onTap,
    this.semanticLabel = 'Gujarat Tourism',
  });

  /// Height and width of the badge, before the kiosk scale is applied.
  final double size;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  State<BrandLogo> createState() => _BrandLogoState();
}

class _BrandLogoState extends State<BrandLogo> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s(widget.size);
    final badge = Container(
      width: s,
      height: s,
      padding: EdgeInsets.all(s * .06),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(s * .22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(s * .16),
        child: Image.asset(
          'assets/brand/gujarat_tourism_logo.png',
          fit: BoxFit.contain,
          cacheWidth: 360,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
    final onTap = widget.onTap;
    return Semantics(
      label: widget.semanticLabel,
      image: onTap == null,
      button: onTap != null,
      child: onTap == null
          ? badge
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => setState(() => _down = true),
              onTapCancel: () => setState(() => _down = false),
              onTapUp: (_) => setState(() => _down = false),
              onTap: onTap,
              child: AnimatedScale(
                scale: _down ? .92 : 1,
                duration: const Duration(milliseconds: 90),
                child: badge,
              ),
            ),
    );
  }
}
