import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';

/// Print a frame-time summary to the log every couple of seconds. Off unless
/// the app is built with `--dart-define=FRAME_LOG=true`.
const _frameLog = bool.fromEnvironment('FRAME_LOG');

/// Set `--dart-define=AUTO_LITE=false` to switch the automatic switch off
/// (used to measure the full-effects build on a fast machine).
const _autoLite = bool.fromEnvironment('AUTO_LITE', defaultValue: true);

/// Light mode: the same screens with the expensive effects left out (blurred
/// glass becomes plain translucent glass, fewer drifting leaves). Chosen
/// automatically when the device cannot keep up, or by hand in Settings.
class LiteModeNotifier extends Notifier<bool> {
  static const key = 'liteMode';
  @override
  bool build() =>
      ref.read(sharedPrefsProvider).getBool(key) ??
      const bool.fromEnvironment('START_LITE');
  static const manualKey = 'liteModeManual';

  /// True once someone chose a mode in Settings: from then on the automatic
  /// switch leaves it alone.
  bool get manual => ref.read(sharedPrefsProvider).getBool(manualKey) ?? false;

  /// Chosen automatically because frames were too slow.
  void setAuto(bool v) {
    state = v;
    ref.read(sharedPrefsProvider).setBool(key, v);
  }

  /// Chosen by hand in Settings.
  void setManual(bool v) {
    state = v;
    ref.read(sharedPrefsProvider)
      ..setBool(key, v)
      ..setBool(manualKey, true);
  }
}

final liteModeProvider = NotifierProvider<LiteModeNotifier, bool>(
  LiteModeNotifier.new,
);

/// Lets any widget ask "should I skip the expensive effects?" without
/// needing a Riverpod ref. Place once, above the navigator.
class PerfScope extends InheritedWidget {
  const PerfScope({super.key, required this.lite, required super.child});
  final bool lite;

  static bool liteOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PerfScope>()?.lite ?? false;

  @override
  bool updateShouldNotify(PerfScope old) => old.lite != lite;
}

/// Decides when to give up on full effects. Fed the total time of each frame
/// drawn; once over a third of the frames in a window were slow, for several
/// windows in a row, [add] returns true.
class SlowFrameJudge {
  SlowFrameJudge({
    this.slowMs = 20,
    this.window = 90,
    this.badWindows = 3,
    this.slowShare = .33,
  });

  /// A frame slower than this is a visible stutter on a 60 Hz screen.
  final double slowMs;
  final int window, badWindows;
  final double slowShare;

  final List<double> _pending = [];
  int _bad = 0;

  /// Share of slow frames in the most recent full window, 0..1.
  double lastSlowShare = 0;

  /// Adds frame times in milliseconds. True when it is time to go light.
  bool add(Iterable<double> frameMs) {
    _pending.addAll(frameMs);
    var go = false;
    while (_pending.length >= window) {
      final w = _pending.sublist(0, window);
      _pending.removeRange(0, window);
      lastSlowShare = w.where((m) => m > slowMs).length / window;
      _bad = lastSlowShare > slowShare ? _bad + 1 : 0;
      if (_bad >= badWindows) go = true;
    }
    return go;
  }
}

/// Watches how long frames really take and switches to light mode when most
/// of them miss their deadline for a sustained stretch. It looks only at
/// frames that were actually drawn, so an idle screen never trips it.
class PerfMonitor extends ConsumerStatefulWidget {
  const PerfMonitor({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PerfMonitor> createState() => _PerfMonitorState();
}

class _PerfMonitorState extends ConsumerState<PerfMonitor> {
  final _judge = SlowFrameJudge();
  static const _window = 90;
  final List<double> _spans = [];
  final List<double> _build = [];
  final List<double> _raster = [];
  int _windowsLogged = 0;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    final ms = [for (final t in timings) t.totalSpan.inMicroseconds / 1000];
    final lite = ref.read(liteModeProvider.notifier);
    if (_autoLite &&
        !ref.read(liteModeProvider) &&
        !lite.manual &&
        _judge.add(ms)) {
      lite.setAuto(true);
      if (_frameLog) debugPrint('FRAMES switched to light mode');
    }
    for (final t in timings) {
      _spans.add(t.totalSpan.inMicroseconds / 1000);
      _build.add(t.buildDuration.inMicroseconds / 1000);
      _raster.add(t.rasterDuration.inMicroseconds / 1000);
    }
    while (_spans.length >= _window) {
      _logWindow(
        _spans.sublist(0, _window),
        _build.sublist(0, _window),
        _raster.sublist(0, _window),
      );
      _spans.removeRange(0, _window);
      _build.removeRange(0, _window);
      _raster.removeRange(0, _window);
    }
  }

  static double _pct(List<double> v, double p) {
    final s = [...v]..sort();
    return s[((s.length - 1) * p).round()];
  }

  static double _mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;

  void _logWindow(List<double> spans, List<double> build, List<double> raster) {
    final slow = spans.where((m) => m > 20).length / spans.length;
    if (_frameLog) {
      debugPrint(
        'FRAMES #${++_windowsLogged} n=${spans.length} '
        'build=${_mean(build).toStringAsFixed(1)}ms '
        'raster=${_mean(raster).toStringAsFixed(1)}ms '
        'p50=${_pct(spans, .5).toStringAsFixed(1)} '
        'p90=${_pct(spans, .9).toStringAsFixed(1)} '
        'p99=${_pct(spans, .99).toStringAsFixed(1)} '
        'slow=${(slow * 100).round()}% '
        'lite=${ref.read(liteModeProvider)}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lite = ref.watch(liteModeProvider);
    return PerfScope(lite: lite, child: widget.child);
  }
}
