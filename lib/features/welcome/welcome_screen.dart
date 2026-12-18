import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/ambient.dart';
import '../../shared/widgets/brand_logo.dart';
import '../../shared/widgets/gir_button.dart';
import '../../shared/widgets/side_scroll.dart';
import '../../shared/widgets/surfaces.dart';
import '../settings/settings_sheet.dart';
import 'jigsaw_hero.dart';

/// Attract screen for Gujarat Tourism: the watercolour backdrop, a painting
/// that breaks into jigsaw pieces and rebuilds itself, the title and one big
/// button. No setup needed.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final muted = ref.watch(mutedProvider);
    const shadow = [Shadow(color: Color(0xAA000000), blurRadius: 6)];
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height * 1.05;
    final textChildren = <Widget>[
      // Location rule.
      Row(
        children: [
          Icon(
            Icons.place_outlined,
            color: GirColors.gold,
            size: context.s(18),
          ),
          SizedBox(width: context.s(6)),
          Text(
            l.locationLine.toUpperCase(),
            maxLines: 1,
            style: TextStyle(
              fontSize: context.s(13),
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: GirColors.gold,
              shadows: shadow,
            ),
          ),
          SizedBox(width: context.s(12)),
          Expanded(
            child: Container(
              height: 1,
              color: GirColors.sandstone.withValues(alpha: .35),
            ),
          ),
        ],
      ),
      SizedBox(height: context.s(6)),
      // Title with a gold full stop.
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              l.appTitle,
              maxLines: 1,
              style: TextStyle(
                fontSize: context.s(56),
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: GirColors.ivory,
                shadows: shadow,
              ),
            ),
            Text(
              '.',
              style: TextStyle(
                fontSize: context.s(56),
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: GirColors.gold,
                shadows: shadow,
              ),
            ),
          ],
        ),
      ),
      Text(
        l.tagline,
        style: TextStyle(
          fontSize: context.s(18),
          height: 1.25,
          color: GirColors.ivory.withValues(alpha: .88),
          fontWeight: FontWeight.w600,
          shadows: shadow,
        ),
      ),
      SizedBox(height: context.s(18)),
      _Pulse(
        child: GirButton(
          label: l.startExploring,
          icon: Icons.arrow_forward_rounded,
          onPressed: () {
            ref.read(audioProvider).play(Sfx.click);
            ref.read(audioProvider).startAmbient();
            onStart();
          },
          expand: true,
        ),
      ),
      SizedBox(height: context.s(8)),
      Row(
        children: [
          GirButton(
            label: languageName(locale.languageCode),
            icon: Icons.translate_rounded,
            style: GirButtonStyle.glass,
            compact: true,
            onPressed: () => showLanguagePicker(context),
          ),
        ],
      ),
    ];
    return Stack(
      fit: StackFit.expand,
      children: [
        // Watercolour backdrop, darkened toward the bottom for the text.
        const ForestBackdrop(imageOpacity: .6),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, .42, .72, 1],
              colors: [
                Color(0x33000000),
                Color(0x00000000),
                Color(0xB3081510),
                Color(0xEE081510),
              ],
            ),
          ),
        ),
        const AmbientLife(),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.s(20),
              context.s(10),
              context.s(20),
              context.s(14),
            ),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Landscape: the painting on the left, the words and
                      // the Start button on the right.
                      Expanded(
                        child: Column(
                          children: [
                            // Room for the corner controls (drawn on top).
                            SizedBox(height: context.s(64)),
                            const Expanded(child: JigsawHero()),
                          ],
                        ),
                      ),
                      SizedBox(width: context.s(24)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(height: context.s(64)),
                            Flexible(
                              child: SideScroll(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: textChildren,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Room for the corner controls, which are drawn on top.
                      SizedBox(height: context.s(64)),
                      // The painting that breaks apart and rebuilds itself.
                      const Expanded(child: JigsawHero()),
                      ...textChildren,
                    ],
                  ),
          ),
        ),
        // Sound, settings and the Gujarat Tourism logo sit above everything
        // else, so the flying puzzle pieces never cover them.
        SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.s(20),
              context.s(10),
              context.s(20),
              0,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: Row(
                children: [
                  RoundIconButton(
                    icon: muted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    onPressed: () =>
                        ref.read(mutedProvider.notifier).set(!muted),
                    tooltip: l.sound,
                    size: 50,
                  ),
                  SizedBox(width: context.s(10)),
                  RoundIconButton(
                    icon: Icons.settings_rounded,
                    onPressed: () => showSettingsSheet(context),
                    tooltip: l.settings,
                    size: 50,
                  ),
                  const Spacer(),
                  const BrandLogo(size: 64),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (_, child) =>
        Transform.scale(scale: 1 + .02 * c.value, child: child),
    child: widget.child,
  );
}
