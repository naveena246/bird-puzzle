import 'package:material_ui/material_ui.dart';

import '../../core/constants/kiosk_constants.dart';
import '../../core/utilities/scale.dart';

/// Keeps the experience a portrait kiosk frame. On a tall screen it fills the
/// window; on wide windows (desktop, tablets in landscape) it centres a portrait
/// frame. [Scale] is derived from the frame width so everything stays
/// proportional from a 360dp phone to a 2160px kiosk.
class KioskFrame extends StatelessWidget {
  const KioskFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0D1B14),
      child: LayoutBuilder(
        builder: (context, c) {
          final maxW = c.maxHeight * KioskDefaults.maxFrameAspect;
          final w = c.maxWidth > maxW ? maxW : c.maxWidth;
          final framed = w < c.maxWidth - 1;
          // Logical size for scale: phones (~390dp) are scale 1; big kiosks scale up.
          final factor = Scale.forWidth(w);
          final content = MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: Size(w, c.maxHeight),
              textScaler: const TextScaler.linear(1),
            ),
            child: Scale(factor: factor, child: child),
          );
          return Center(
            child: DecoratedBox(
              decoration: framed
                  ? const BoxDecoration(
                      boxShadow: [
                        BoxShadow(color: Color(0x88000000), blurRadius: 40),
                      ],
                    )
                  : const BoxDecoration(),
              child: ClipRect(
                child: SizedBox(width: w, height: c.maxHeight, child: content),
              ),
            ),
          );
        },
      ),
    );
  }
}
