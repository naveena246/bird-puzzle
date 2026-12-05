import 'package:material_ui/material_ui.dart';

import '../../core/constants/kiosk_constants.dart';
import '../../core/utilities/scale.dart';

/// The maker's line, in light spaced capitals at the bottom centre of every
/// screen and over every popup.
///
/// It sits above the whole app, and adds its own height to the bottom safe
/// area so screens lay out above it while their backgrounds still reach the
/// edge. It never takes a touch.
class BrandFooter extends StatelessWidget {
  const BrandFooter({super.key, required this.child});
  final Widget child;

  /// Height kept free for the line, before the kiosk scale is applied. It is
  /// taller than the text so there is a clear gap above it, and content that
  /// scrolls or ends there does not crowd the line.
  static const height = 32.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final extra = EdgeInsets.only(bottom: context.s(height));
    return Stack(
      fit: StackFit.expand,
      children: [
        MediaQuery(
          data: mq.copyWith(
            padding: mq.padding + extra,
            viewPadding: mq.viewPadding + extra,
          ),
          child: child,
        ),
        Positioned(
          left: context.s(8),
          right: context.s(8),
          bottom: mq.padding.bottom + context.s(4),
          child: IgnorePointer(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  KioskDefaults.footerLine,
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    inherit: false,
                    textBaseline: TextBaseline.alphabetic,
                    fontFamily: 'Jost',
                    fontWeight: FontWeight.w400,
                    fontSize: context.s(9.5),
                    letterSpacing: context.s(1.3),
                    height: 1.2,
                    color: const Color(0xD9FFF7E8),
                    shadows: const [
                      Shadow(color: Color(0x99000000), blurRadius: 3),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
