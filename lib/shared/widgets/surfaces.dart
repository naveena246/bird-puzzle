import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';

/// Warm parchment surface with a hand-bound inner border and soft paper grain.
class ParchmentPanel extends StatelessWidget {
  const ParchmentPanel({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.color,
    this.shadow = true,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final Color? color;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final r = context.s(radius ?? GirRadii.lg);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? GirColors.parchment,
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: GirColors.sandstone, width: context.s(1.5)),
        boxShadow: shadow ? GirShadows.soft : null,
        gradient: color == null
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF9EED6),
                  GirColors.parchment,
                  Color(0xFFEEDDB8),
                ],
              )
            : null,
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(context.s(14)),
        child: child,
      ),
    );
  }
}

/// Heading label: translucent dark glass with a hairline edge, readable over
/// the painted backdrop. (Kept under its old name so call sites don't change.)
class WoodSign extends StatelessWidget {
  const WoodSign({
    super.key,
    required this.text,
    this.fontSize = 22,
    this.padding,
    this.maxLines = 2,
  });
  final String text;
  final double fontSize;
  final EdgeInsetsGeometry? padding;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x800E1E33),
        borderRadius: BorderRadius.circular(context.s(16)),
        border: Border.all(
          color: const Color(0x40FFF8E9),
          width: context.s(1.2),
        ),
      ),
      child: Padding(
        padding:
            padding ??
            EdgeInsets.symmetric(
              horizontal: context.s(24),
              vertical: context.s(10),
            ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: context.s(fontSize),
            fontWeight: FontWeight.w700,
            color: GirColors.ivory,
            height: 1.15,
          ),
        ),
      ),
    );
  }
}

/// Forest backdrop used behind every screen: watercolor wash over deep green.
class ForestBackdrop extends StatelessWidget {
  const ForestBackdrop({super.key, this.child, this.imageOpacity = .32});
  final Widget? child;
  final double imageOpacity;

  @override
  Widget build(BuildContext context) {
    // The backdrop never changes, so it is its own cached layer: whatever is
    // animating on top does not make it be drawn again.
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              GirColors.forestDark,
              GirColors.deepForest,
              Color(0xFF173F66),
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Alpha applied while drawing the image. An Opacity widget here made
            // the GPU draw the whole screen into a spare buffer every frame.
            Image.asset(
              // Already tinted sky blue: tinting it live costs every frame.
              'assets/puzzles/backdrop_sky.webp',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              gaplessPlayback: true,
              cacheWidth: 1440,
              opacity: AlwaysStoppedAnimation(imageOpacity),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.1,
                  colors: [Color(0x00000000), Color(0x99061428)],
                ),
              ),
            ),
            ?child,
          ],
        ),
      ),
    );
  }
}
