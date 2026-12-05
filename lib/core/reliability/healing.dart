import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import 'circuit_breaker.dart';
import 'reliability.dart';

/// Bumped to rebuild a failed screen from scratch.
class HealCount extends Notifier<int> {
  @override
  int build() => 0;
  void rebuild() => state++;
}

final healProvider = NotifierProvider<HealCount, int>(HealCount.new);

/// Remembers which games keep failing, so they are rested for a while.
final breakerProvider = Provider<CircuitBreaker>((ref) => CircuitBreaker());

/// Test builds only: fails to build while a "build" fault is active.
class FaultPoint extends StatelessWidget {
  const FaultPoint({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!faultsEnabled) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: Reliability.instance.brokenGame,
      builder: (context, broken, _) => broken
          ? Builder(builder: (_) => throw StateError('injected build error'))
          : child,
    );
  }
}

/// Keeps the app healthy while it runs for days: frees memory when Android
/// asks, and refreshes the idle start screen every few hours.
class Maintenance extends ConsumerStatefulWidget {
  const Maintenance({
    super.key,
    required this.isResting,
    required this.onMemoryPressure,
    required this.child,
    this.quietFor = const Duration(minutes: 10),
    this.refreshEvery = const Duration(hours: 6),
  });

  /// True when nobody is mid-way through anything (the start screen).
  final bool Function() isResting;
  final VoidCallback onMemoryPressure;
  final Duration quietFor, refreshEvery;
  final Widget child;

  @override
  ConsumerState<Maintenance> createState() => _MaintenanceState();
}

class _MaintenanceState extends ConsumerState<Maintenance>
    with WidgetsBindingObserver {
  /// Minutes without a touch, and since the last refresh. Counted by a timer
  /// rather than the clock, so a wrong or changed device time cannot matter.
  Duration _quiet = Duration.zero, _since = Duration.zero;
  Timer? _timer;
  static const _tick = Duration(minutes: 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSizeBytes = 96 << 20;
    cache.maximumSize = 150;
    _timer = Timer.periodic(_tick, (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _freeImages() {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  }

  @override
  void didHaveMemoryPressure() {
    // Android also says this to any app that goes to the background, which is
    // no sign that the device is too weak for the full effects.
    final onScreen =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    Reliability.instance.log(
      onScreen
          ? 'memory pressure: images freed, lighter effects'
          : 'memory trimmed while in the background',
    );
    _freeImages();
    if (onScreen) widget.onMemoryPressure();
  }

  void _check() {
    _quiet += _tick;
    _since += _tick;
    if (_since < widget.refreshEvery ||
        _quiet < widget.quietFor ||
        !widget.isResting()) {
      return;
    }
    _since = Duration.zero;
    Reliability.instance.log('idle maintenance: start screen refreshed');
    _freeImages();
    ref.read(healProvider.notifier).rebuild();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _quiet = Duration.zero,
    child: widget.child,
  );
}

/// Shown when a visitor picks a game that is resting after repeated failures.
class RestingNotice extends StatelessWidget {
  const RestingNotice({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ColoredBox(
      color: const Color(0xFF173126),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.spa_rounded, color: Color(0xFFE8B653), size: 64),
              const SizedBox(height: 16),
              Text(
                l.gameResting,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFFFF7E8), fontSize: 20),
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: onBack, child: Text(l.backToGames)),
            ],
          ),
        ),
      ),
    );
  }
}
