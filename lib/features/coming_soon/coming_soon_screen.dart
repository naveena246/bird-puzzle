import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../games/game_def.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/art/painted.dart';
import '../../shared/widgets/gir_button.dart';
import '../../shared/widgets/surfaces.dart';
import '../hub/hub_art.dart';

/// Shown for games whose watercolour artwork has not been painted yet.
/// Deliberately uses only the bundled paintings — no vector illustration.
class ComingSoonScreen extends ConsumerWidget {
  const ComingSoonScreen({super.key, required this.def, required this.onBack});
  final GameDef def;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ForestBackdrop(imageOpacity: .25),
        // Soft watercolour wash of the river painting behind the card.
        Opacity(
          opacity: .35,
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Image.asset(
              'assets/puzzles/river.jpg',
              fit: BoxFit.cover,
              cacheWidth: 600,
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.all(context.s(14)),
            child: Column(
              children: [
                Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      onPressed: onBack,
                      tooltip: l.home,
                    ),
                    SizedBox(width: context.s(8)),
                    Expanded(
                      child: WoodSign(
                        text: def.title(l),
                        fontSize: 22,
                        maxLines: 2,
                      ),
                    ),
                    SizedBox(width: context.s(54)),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: ParchmentPanel(
                        padding: EdgeInsets.all(context.s(20)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PaintedMedallion(
                              crop: hubCrop(def.id),
                              size: context.s(200),
                              washed: true,
                              radius: 28,
                            ),
                            SizedBox(height: context.s(16)),
                            Text(
                              l.comingSoon,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: context.s(30),
                                fontWeight: FontWeight.w700,
                                color: GirColors.terracotta,
                              ),
                            ),
                            SizedBox(height: context.s(8)),
                            Text(
                              l.comingSoonBody,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: context.s(17),
                                color: GirColors.earth,
                                height: 1.25,
                              ),
                            ),
                            SizedBox(height: context.s(10)),
                            Text(
                              def.how(l),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: context.s(14),
                                color: GirColors.olive,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                GirButton(
                  label: l.backToGames,
                  icon: Icons.grid_view_rounded,
                  onPressed: onBack,
                  expand: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
