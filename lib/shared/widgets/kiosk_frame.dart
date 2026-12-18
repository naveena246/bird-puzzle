import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/utilities/scale.dart';

/// Fills the whole window, in either orientation, and sets the [Scale].
///
/// The same app runs on a portrait kiosk (1080 x 1920) and a landscape kiosk
/// (1920 x 1080). Sizes are scaled from the SHORTER side of the window, so
/// buttons and type are the same physical size on both, and screens use
/// `MediaQuery.size` (or a `LayoutBuilder`) to switch between their tall and
/// wide layouts.
class KioskFrame extends StatelessWidget {
  const KioskFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0D1B14),
      child: LayoutBuilder(
        builder: (context, c) {
          final factor = Scale.forWidth(math.min(c.maxWidth, c.maxHeight));
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: Size(c.maxWidth, c.maxHeight),
              textScaler: const TextScaler.linear(1),
            ),
            child: Scale(
              factor: factor,
              child: ClipRect(child: child),
            ),
          );
        },
      ),
    );
  }
}
