import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/frosted.dart';
import 'idle_policy.dart';
import 'kiosk_platform.dart';

/// Resets the kiosk after inactivity. Pointer activity (down / move / up)
/// resets the timer, and while ANY finger is down the visitor counts as
/// interacting, so an in-progress drag is never reset.
class KioskIdleWatcher extends ConsumerStatefulWidget {
  const KioskIdleWatcher({
    super.key,
    required this.child,
    required this.onReset,
    this.secondsFor,
    this.tick = const Duration(milliseconds: 500),
  });
  final Widget child;
  final VoidCallback onReset;

  /// Idle timeout for the current screen, given the configured one. Return 0
  /// for no timer on this screen. Null means always the configured timeout.
  final int Function(int configured)? secondsFor;
  final Duration tick;

  @override
  ConsumerState<KioskIdleWatcher> createState() => _KioskIdleWatcherState();
}

class _KioskIdleWatcherState extends ConsumerState<KioskIdleWatcher> {
  DateTime _last = DateTime.now();
  final Set<int> _down = {};
  Timer? _timer;
  int? _warning; // remaining seconds, when the banner is visible

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.tick, (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _touch() {
    _last = DateTime.now();
    if (_warning != null) setState(() => _warning = null);
  }

  void _check() {
    final int configured = ref.read(idleSecondsProvider);
    final int seconds = widget.secondsFor?.call(configured) ?? configured;
    if (seconds <= 0) {
      // No timer here (the start screen); count from when the visitor leaves.
      _last = DateTime.now();
      if (_warning != null) setState(() => _warning = null);
      return;
    }
    final policy = IdlePolicy(
      timeout: Duration(seconds: seconds),
      warningLead: Duration(seconds: seconds < 30 ? seconds ~/ 3 : 15),
    );
    final st = policy.status(
      DateTime.now().difference(_last),
      interacting: _down.isNotEmpty,
    );
    switch (st.phase) {
      case IdlePhase.active:
        if (_warning != null) setState(() => _warning = null);
      case IdlePhase.warning:
        if (_warning != st.remainingSeconds) {
          setState(() => _warning = st.remainingSeconds);
        }
      case IdlePhase.reset:
        _last = DateTime.now();
        setState(() => _warning = null);
        widget.onReset();
        KioskPlatform.reassert();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        _down.add(e.pointer);
        _touch();
      },
      onPointerMove: (_) => _touch(),
      onPointerUp: (e) {
        _down.remove(e.pointer);
        _touch();
      },
      onPointerCancel: (e) {
        _down.remove(e.pointer);
        _touch();
      },
      child: Focus(
        autofocus: false,
        onKeyEvent: (_, _) {
          _touch();
          return KeyEventResult.ignored;
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (_warning != null)
              Positioned.fill(
                child: IgnorePointer(child: _IdlePopup(seconds: _warning!)),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Still there?" countdown: a frosted popup over a blurred screen. Touching
/// anywhere dismisses it (the watcher resets on any pointer event).
class _IdlePopup extends StatelessWidget {
  const _IdlePopup({required this.seconds});
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const FrostedBackdrop(sigma: 12, dim: .45),
          Center(
            child: Padding(
              padding: EdgeInsets.all(context.s(18)),
              child: FrostedPanel(
                maxWidth: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.touch_app_rounded,
                      color: GirColors.gold,
                      size: context.s(40),
                    ),
                    SizedBox(height: context.s(10)),
                    Text(
                      '$seconds',
                      style: TextStyle(
                        fontSize: context.s(64),
                        fontWeight: FontWeight.w700,
                        color: GirColors.gold,
                        height: 1,
                      ),
                    ),
                    SizedBox(height: context.s(10)),
                    Text(
                      l.idleWarning(seconds),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.s(17),
                        fontWeight: FontWeight.w600,
                        color: GirColors.ivory,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
