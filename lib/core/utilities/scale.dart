import 'package:material_ui/material_ui.dart';

/// Responsive scale: all sizes are authored for a phone that is 390dp across its
/// shorter side and multiplied by [Scale.of(context)], so kiosk screens (up to
/// 2160x3840, portrait or landscape) get proportionally larger touch targets
/// and type.
class Scale extends InheritedWidget {
  const Scale({super.key, required this.factor, required super.child});
  final double factor;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Scale>()?.factor ?? 1.0;

  /// Compute the factor from the frame's shorter side.
  static double forWidth(double w) => (w / 390).clamp(0.85, 6.0);

  @override
  bool updateShouldNotify(Scale old) => old.factor != factor;
}

extension ScaleX on BuildContext {
  double get k => Scale.of(this);
  double s(double v) => v * Scale.of(this);
}
