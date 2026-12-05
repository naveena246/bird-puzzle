/// Kiosk timing defaults (configurable from settings / kiosk config).
abstract final class KioskDefaults {
  static const idleTimeout = Duration(seconds: 90);
  static const warningLead = Duration(seconds: 15);

  /// How long the finish message stays before the kiosk returns to the start.
  static const completionExit = Duration(seconds: 10);

  /// Inactivity inside a game before the kiosk returns to the start screen.
  static const gameIdleTimeout = Duration(seconds: 30);

  /// Code that unlocks the "Display effects" choice in Settings. It only
  /// keeps visitors out of that one row; it is not real security (the app
  /// ships with no internet and no accounts).
  /// The maker's line at the bottom of every screen (`BrandFooter`). English
  /// in every language.
  static const footerLine = 'POWERED BY BYTEOSAURUS  |  © 2026';

  static const settingsPin = '578319';
  static const maxFrameAspect = 0.72; // width/height of the portrait frame
}
