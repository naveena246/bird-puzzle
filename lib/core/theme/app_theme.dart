import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

ThemeData buildGirTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: GirColors.deepForest,
    primary: GirColors.deepForest,
    secondary: GirColors.gold,
    surface: GirColors.parchment,
    brightness: Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: GirColors.deepForest,
    fontFamily: GirText.latin,
    fontFamilyFallback: GirText.fallback,
    splashFactory: NoSplash.splashFactory,
    textTheme: ThemeData.light().textTheme.apply(
      fontFamily: GirText.latin,
      bodyColor: GirColors.earth,
      displayColor: GirColors.earth,
    ),
  );
}
