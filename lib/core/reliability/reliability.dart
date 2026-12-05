import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Test builds only (`--dart-define=FAULTS=true`): lets a fault be injected to
/// prove the recovery works. See docs/reliability.md.
const faultsEnabled = bool.fromEnvironment('FAULTS');

/// The self-healing core: error capture, the heartbeat to the native watchdog,
/// and the diagnostics log. Everything works offline and does nothing harmful
/// where there is no native side (tests, desktop).
class Reliability {
  Reliability._();
  static final instance = Reliability._();

  static const _channel = MethodChannel('gir_puzzle/kiosk');
  static const _beatEvery = Duration(seconds: 2);

  /// Called (once per frame at most) after part of the screen failed to build.
  VoidCallback? onBrokenScreen;

  /// Test builds: true while the current game should fail to build.
  final brokenGame = ValueNotifier<bool>(false);

  Timer? _beat;
  bool _brokenPending = false;
  String _lastLine = '';
  int _repeats = 0;

  /// Catches everything Flutter lets slip. Call before `runApp`.
  void install() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      log('flutter error: ${details.exceptionAsString()}');
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      log('unhandled error: $error');
      return true; // handled: the kiosk carries on
    };
    ErrorWidget.builder = (details) {
      reportBroken();
      return const BrokenPlaceholder();
    };
  }

  /// A widget could not be built. Recovery runs after the frame.
  void reportBroken() {
    if (_brokenPending) return;
    _brokenPending = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _brokenPending = false;
        onBrokenScreen?.call();
      })
      ..scheduleFrame();
  }

  /// Starts the heartbeat the native watchdog listens for.
  void startHeartbeat() {
    _beat ??= Timer.periodic(_beatEvery, (_) => _invoke('beat'));
    _invoke('beat');
    if (faultsEnabled) _watchForFaults();
  }

  /// Adds a line to the offline diagnostics log. Repeats are collapsed, so a
  /// fault that fires every frame cannot flood it.
  void log(String message) {
    final line = message.split('\n').first;
    if (line == _lastLine && ++_repeats % 100 != 0) return;
    if (line != _lastLine) _repeats = 0;
    _lastLine = line;
    _invoke('log', _repeats == 0 ? line : '$line (x$_repeats)');
  }

  Future<T?> _invoke<T>(String method, [Object? argument]) async {
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  void _watchForFaults() {
    Timer.periodic(const Duration(seconds: 1), (_) async {
      final fault = await _invoke<String>('takeFault');
      if (fault == null) return;
      log('TEST fault injected: $fault');
      switch (fault) {
        case 'dartfreeze':
          Future<void>.delayed(const Duration(milliseconds: 300), () {
            while (true) {}
          });
        case 'build':
          brokenGame.value = true;
        case 'async':
          Future<void>.error(StateError('injected async error'));
        default:
          await _invoke<void>('nativeFault', fault);
      }
    });
  }
}

/// What shows for the instant between a widget failing and being rebuilt: a
/// plain patch of forest green, never a red or grey error box.
class BrokenPlaceholder extends StatelessWidget {
  const BrokenPlaceholder({super.key});
  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF173126), child: SizedBox.expand());
}

/// Drops any saved setting whose type is wrong (a damaged or foreign file), so
/// reading it can never stop the app from starting. Returns the keys removed.
Future<List<String>> repairSettings(SharedPreferences prefs) async {
  const types = <String, Type>{
    'locale': String,
    'muted': bool,
    'idleSeconds': int,
    'liteMode': bool,
    'liteModeManual': bool,
  };
  final removed = <String>[];
  for (final entry in types.entries) {
    final v = prefs.get(entry.key);
    if (v == null) continue;
    final ok = switch (entry.value) {
      const (String) => v is String && const ['gu', 'en', 'hi'].contains(v),
      const (bool) => v is bool,
      _ => v is int && v >= 15 && v <= 3600,
    };
    if (!ok) {
      await prefs.remove(entry.key);
      removed.add(entry.key);
    }
  }
  return removed;
}
