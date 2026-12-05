import 'package:material_ui/material_ui.dart';

import '../../core/constants/kiosk_constants.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/ambient.dart';
import '../../shared/widgets/frosted.dart';
import '../../shared/widgets/gir_button.dart';
import 'celebration.dart';

String formatDuration(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Short, positive finish message shared by all 14 games (also used for the
/// "time's up" message).
///
/// It is deliberately brief: Done goes back to the game chooser, an optional
/// replay button plays the same game again, and the screen returns to the
/// chooser by itself after [KioskDefaults.completionExit] so a busy exhibit
/// keeps moving. The finished picture stays visible behind a light blur.
class CompletionOverlay extends StatefulWidget {
  const CompletionOverlay({
    super.key,
    required this.onExit,
    this.onReplay,
    this.title,
    this.message,
    this.icon = Icons.check_rounded,
    this.celebrate = true,
    this.exitAfter = KioskDefaults.completionExit,
  });

  /// Plays the same game again. When null there is no replay button.
  final VoidCallback? onReplay;

  /// Defaults to "Well done" and the "next part of the exhibition" line.
  final String? title, message;
  final IconData icon;

  /// Confetti and a trophy for a finished game. Off for "time's up", which
  /// shows [icon] instead.
  final bool celebrate;

  /// Called when the visitor taps Done, or when the timer runs out. Called at
  /// most once.
  final VoidCallback onExit;
  final Duration exitAfter;

  @override
  State<CompletionOverlay> createState() => _CompletionOverlayState();
}

class _CompletionOverlayState extends State<CompletionOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _timer = AnimationController(
    vsync: this,
    duration: widget.exitAfter,
  );
  bool _exited = false;

  @override
  void initState() {
    super.initState();
    _timer
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _exit();
      })
      ..forward();
  }

  void _exit() {
    if (_exited) return;
    _exited = true;
    widget.onExit();
  }

  void _replay() {
    if (_exited) return;
    _exited = true;
    widget.onReplay!();
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Light blur and dim: the finished picture is still easy to see.
        const FrostedBackdrop(sigma: 6, dim: .32),
        const AmbientLife(leaves: 12, butterflies: 2),
        // Behind the popup, so the confetti bursts out from under it.
        if (widget.celebrate) const CelebrationConfetti(),
        Center(
          child: Padding(
            padding: EdgeInsets.all(context.s(20)),
            child: Material(
              type: MaterialType.transparency,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: .88, end: 1),
                duration: GirDurations.slow,
                curve: Curves.easeOutBack,
                builder: (context, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: FrostedPanel(
                  maxWidth: 380,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.celebrate)
                        Center(child: CelebrationTrophy(size: context.s(128)))
                      else
                        Center(
                          child: Container(
                            width: context.s(64),
                            height: context.s(64),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0x33E8B653),
                              border: Border.all(
                                color: GirColors.gold.withValues(alpha: .7),
                                width: context.s(1.5),
                              ),
                            ),
                            child: Icon(
                              widget.icon,
                              color: GirColors.gold,
                              size: context.s(38),
                            ),
                          ),
                        ),
                      SizedBox(height: context.s(14)),
                      Text(
                        widget.title ?? l.wellDone,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.s(26),
                          fontWeight: FontWeight.w700,
                          color: GirColors.ivory,
                          height: 1.15,
                        ),
                      ),
                      SizedBox(height: context.s(6)),
                      Text(
                        widget.message ?? l.finishHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.s(16),
                          height: 1.3,
                          color: GirColors.ivory.withValues(alpha: .86),
                        ),
                      ),
                      SizedBox(height: context.s(18)),
                      GirButton(
                        label: l.done,
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _exit,
                        expand: true,
                      ),
                      if (widget.onReplay != null) ...[
                        SizedBox(height: context.s(8)),
                        GirButton(
                          label: l.replay,
                          icon: Icons.replay_rounded,
                          onPressed: _replay,
                          style: GirButtonStyle.glass,
                          expand: true,
                        ),
                      ],
                      SizedBox(height: context.s(14)),
                      AnimatedBuilder(
                        animation: _timer,
                        builder: (context, _) {
                          final left =
                              (widget.exitAfter.inMilliseconds *
                                      (1 - _timer.value) /
                                      1000)
                                  .ceil()
                                  .clamp(0, 999);
                          return Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: 1 - _timer.value,
                                  minHeight: context.s(5),
                                  backgroundColor: const Color(0x33FFF8E9),
                                  valueColor: const AlwaysStoppedAnimation(
                                    GirColors.gold,
                                  ),
                                ),
                              ),
                              SizedBox(height: context.s(8)),
                              Text(
                                l.returningIn(left),
                                style: TextStyle(
                                  fontSize: context.s(13),
                                  color: GirColors.sandstone,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // A few pieces fall in front of the popup too.
        if (widget.celebrate) const CelebrationConfetti(front: true),
      ],
    );
  }
}
