import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/perf/perf.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import 'gir_button.dart';

/// The app's one popup style: a frosted-glass card centred over a blurred,
/// dimmed copy of whatever is behind it.

/// Blurred, dimmed layer that fills its parent. [onTap] dismisses.
class FrostedBackdrop extends StatelessWidget {
  const FrostedBackdrop({
    super.key,
    this.onTap,
    this.sigma = 14,
    this.dim = .4,
    this.child,
  });
  final VoidCallback? onTap;
  final double sigma, dim;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final lite = PerfScope.liteOf(context);
    // Light mode: no full-screen blur, a slightly darker dim instead.
    final shade = ColoredBox(
      color: Color.fromRGBO(6, 16, 12, lite ? (dim + .22).clamp(0, .85) : dim),
      child: child ?? const SizedBox.expand(),
    );
    return ClipRect(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: lite
            ? shade
            : BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: shade,
              ),
      ),
    );
  }
}

/// Frosted-glass card.
class FrostedPanel extends StatelessWidget {
  const FrostedPanel({
    super.key,
    required this.child,
    this.padding,
    this.maxWidth = 440,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(context.s(28));
    final lite = PerfScope.liteOf(context);
    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x40FFFFFF), Color(0x14FFFFFF)],
        ),
        border: Border.all(
          color: const Color(0x59FFF8E9),
          width: context.s(1.2),
        ),
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(context.s(22)),
        child: child,
      ),
    );
    // The tint sits under the gradient (a decoration with a gradient ignores
    // its own colour). Without the blur behind it the glass needs more body to
    // stay legible.
    final glass = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        color: lite ? const Color(0xEB081510) : const Color(0x66081510),
      ),
      child: body,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: context.s(maxWidth)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          boxShadow: [
            BoxShadow(
              color: const Color(0x66000000),
              blurRadius: lite ? 14 : 40,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: r,
          child: lite
              ? glass
              : BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: glass,
                ),
        ),
      ),
    );
  }
}

/// Shows [builder] as a centred frosted popup. Dismisses on a tap outside
/// unless [dismissible] is false.
Future<T?> showFrosted<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'close',
    barrierColor: Colors.transparent,
    transitionDuration: GirDurations.medium,
    pageBuilder: (ctx, _, _) => Stack(
      fit: StackFit.expand,
      children: [
        FrostedBackdrop(
          onTap: dismissible ? () => Navigator.of(ctx).pop() : null,
        ),
        Center(
          child: Padding(
            padding:
                EdgeInsets.all(ctx.s(16)) +
                EdgeInsets.only(bottom: MediaQuery.paddingOf(ctx).bottom),
            child: Material(
              type: MaterialType.transparency,
              child: SingleChildScrollView(child: builder(ctx)),
            ),
          ),
        ),
      ],
    ),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: .94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// A one-button help message: icon, title, text and a "got it" button.
class FrostedNotice extends StatelessWidget {
  const FrostedNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.onDone,
  });
  final IconData icon;
  final String title, body, buttonLabel;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => FrostedPanel(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            child: Icon(icon, color: GirColors.gold, size: context.s(32)),
          ),
        ),
        SizedBox(height: context.s(14)),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: GirColors.ivory,
            fontSize: context.s(22),
            fontWeight: FontWeight.w800,
            decoration: TextDecoration.none,
          ),
        ),
        SizedBox(height: context.s(8)),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: GirColors.ivory.withValues(alpha: .86),
            fontSize: context.s(16),
            height: 1.35,
            decoration: TextDecoration.none,
          ),
        ),
        SizedBox(height: context.s(16)),
        GirButton(
          label: buttonLabel,
          icon: Icons.check_rounded,
          onPressed: onDone,
          expand: true,
        ),
      ],
    ),
  );
}

/// Standard "are you sure?" message: icon, title, text and two buttons. The
/// safe choice ([cancelLabel]) is the gold, primary button.
class FrostedConfirm extends StatelessWidget {
  const FrostedConfirm({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
  });
  final IconData icon;
  final String title, body, cancelLabel, confirmLabel;
  final VoidCallback onCancel, onConfirm;

  @override
  Widget build(BuildContext context) => FrostedPanel(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            child: Icon(icon, color: GirColors.gold, size: context.s(32)),
          ),
        ),
        SizedBox(height: context.s(14)),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.s(24),
            fontWeight: FontWeight.w700,
            color: GirColors.ivory,
            height: 1.15,
          ),
        ),
        SizedBox(height: context.s(8)),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.s(16),
            height: 1.3,
            color: GirColors.ivory.withValues(alpha: .86),
          ),
        ),
        SizedBox(height: context.s(20)),
        GirButton(
          label: cancelLabel,
          icon: Icons.play_arrow_rounded,
          onPressed: onCancel,
          expand: true,
        ),
        SizedBox(height: context.s(8)),
        GirButton(
          label: confirmLabel,
          icon: Icons.logout_rounded,
          onPressed: onConfirm,
          style: GirButtonStyle.glass,
          compact: true,
          expand: true,
        ),
      ],
    ),
  );
}
