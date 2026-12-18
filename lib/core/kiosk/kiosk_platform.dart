import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

/// Application-level fullscreen. OS-level lockdown (shell replacement,
/// auto-start, power restore) is deliberately separate; see docs/KIOSK.md.
abstract final class KioskPlatform {
  static const _channel = MethodChannel('gir_puzzle/kiosk');

  /// True when the kiosk was set up for the full screen lock (this app is
  /// Android's "device owner").
  static Future<bool> isDeviceOwner() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>('isDeviceOwner') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Removes the full screen lock for good, so the app can be uninstalled. The
  /// caller must have asked for the passcode first.
  static Future<void> releaseDevice() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _channel.invokeMethod<void>('release');
  }

  /// Closes the app. The caller must have asked for the passcode first. When
  /// this app is the device's home screen, Android would simply start it
  /// again, so the native side opens the home-app settings first.
  static Future<void> quit() async {
    if (kIsWeb) return;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        try {
          await _channel.invokeMethod<void>('quit');
        } on PlatformException {
          await SystemNavigator.pop();
        }
      case TargetPlatform.windows:
        await windowManager.destroy();
      default:
        await SystemNavigator.pop();
    }
  }

  static Future<void> enter() async {
    if (kIsWeb) return;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // No orientation is forced here: the manifest says `fullUser`, so the
        // device's own rotation setting decides. One kiosk is mounted in
        // portrait and the other in landscape; the screens lay themselves out
        // for whichever it is. See docs/kiosk.md.
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      case TargetPlatform.windows:
        await windowManager.ensureInitialized();
        const options = WindowOptions(
          titleBarStyle: TitleBarStyle.hidden,
          backgroundColor: Color(0xFF173126),
        );
        await windowManager.waitUntilReadyToShow(options, () async {
          await windowManager.setFullScreen(true);
          await windowManager.show();
          await windowManager.focus();
        });
      default:
        break;
    }
  }

  /// Re-assert immersive mode (Android can drop it when a system bar is swiped).
  static Future<void> reassert() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }
}
