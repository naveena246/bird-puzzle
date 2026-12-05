import 'package:flutter/painting.dart';

/// Centralised design tokens for the Gir Puzzle design system.
/// Every colour, radius, shadow and timing used in the app is defined here.
abstract final class GirColors {
  static const deepForest = Color(0xFF284D37);
  static const leaf = Color(0xFF809B57);
  static const gold = Color(0xFFE8B653);
  static const terracotta = Color(0xFFBE7048);
  static const parchment = Color(0xFFF5E8CB);
  static const earth = Color(0xFF614535);
  static const sandstone = Color(0xFFDFC9A1);
  static const olive = Color(0xFF68784A);
  static const water = Color(0xFF6C9DAB);
  static const ivory = Color(0xFFFFF8E9);

  // Derived tones (kept here so no widget invents its own colours).
  static const earthDark = Color(0xFF3E2B20);
  static const goldDeep = Color(0xFFB98A2E);
  static const forestDark = Color(0xFF173126);
  static const correct = Color(0xFF6FA35A);
  static const gentleWrong = Color(0xFFD98A5F);

  // Carved-wood UI kit (signs, frames, buttons).
  static const woodLight = Color(0xFFB9824E);
  static const wood = Color(0xFF946238);
  static const woodDark = Color(0xFF5B3B26);
  static const woodOutline = Color(0xFF2E1D12);
  static const leafBright = Color(0xFF8FC24A);
  static const leafDeep = Color(0xFF4F7F2B);
}

abstract final class GirSpacing {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;
}

abstract final class GirRadii {
  static const double sm = 8, md = 14, lg = 22, xl = 32, pill = 999;
}

abstract final class GirDurations {
  static const fast = Duration(milliseconds: 140);
  static const medium = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 520);
  static const settle = Duration(milliseconds: 220);
  static const page = Duration(milliseconds: 380);
}

abstract final class GirShadows {
  static const soft = [
    BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 5)),
  ];
  static const lifted = [
    BoxShadow(color: Color(0x55000000), blurRadius: 22, offset: Offset(0, 12)),
  ];
  static const piece = [
    BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(1, 3)),
  ];
}

abstract final class GirText {
  static const latin = 'Baloo';
  static const gujarati = 'BalooGu';
  static const devanagari = 'BalooHi';
  static const fallback = ['BalooGu', 'BalooHi', 'NotoGu'];
}
