import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/audio/audio_service.dart';
import '../../core/kiosk/kiosk_platform.dart';
import '../../core/perf/perf.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/frosted.dart';
import '../../shared/widgets/gir_button.dart';
import 'pin_pad.dart';

/// The app's languages: code and the name written in that language.
const appLanguages = [('gu', 'ગુજરાતી'), ('en', 'English'), ('hi', 'हिन्दी')];

String languageName(String code) => appLanguages
    .firstWhere((e) => e.$1 == code, orElse: () => appLanguages[1])
    .$2;

/// Language chooser as a centred frosted popup.
Future<void> showLanguagePicker(BuildContext context) =>
    showFrosted<void>(context, builder: (_) => const _LanguagePicker());

class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final current = ref.watch(localeProvider).languageCode;
    return FrostedPanel(
      maxWidth: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.language,
                  style: TextStyle(
                    fontSize: context.s(24),
                    fontWeight: FontWeight.w700,
                    color: GirColors.ivory,
                  ),
                ),
              ),
              RoundIconButton(
                icon: Icons.close,
                size: 44,
                tooltip: l.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          SizedBox(height: context.s(12)),
          for (final (code, name) in appLanguages)
            Padding(
              padding: EdgeInsets.only(bottom: context.s(8)),
              child: Semantics(
                button: true,
                selected: current == code,
                label: name,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    ref.read(localeProvider.notifier).set(Locale(code));
                    ref.read(audioProvider).play(Sfx.click);
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    height: context.s(58),
                    padding: EdgeInsets.symmetric(horizontal: context.s(18)),
                    decoration: BoxDecoration(
                      color: current == code
                          ? const Color(0x33E8B653)
                          : const Color(0x12FFFFFF),
                      borderRadius: BorderRadius.circular(context.s(16)),
                      border: Border.all(
                        color: current == code
                            ? GirColors.gold
                            : const Color(0x33FFF8E9),
                        width: context.s(current == code ? 1.6 : 1.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: TextStyle(
                              fontSize: context.s(20),
                              fontWeight: FontWeight.w700,
                              color: GirColors.ivory,
                            ),
                          ),
                        ),
                        Icon(
                          current == code
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: current == code
                              ? GirColors.gold
                              : const Color(0x99FFF8E9),
                          size: context.s(24),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Settings as a centred frosted popup.
Future<void> showSettingsSheet(BuildContext context) =>
    showFrosted<void>(context, builder: (_) => const _SettingsSheet());

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final muted = ref.watch(mutedProvider);
    final lite = ref.watch(liteModeProvider);
    final size = MediaQuery.sizeOf(context);
    // Landscape: two columns, so the popup stays within a wide, low screen.
    final wide = size.width > size.height * 1.05;
    final title = Row(
      children: [
        Expanded(
          child: Text(
            l.settings,
            style: TextStyle(
              fontSize: context.s(26),
              fontWeight: FontWeight.w700,
              color: GirColors.ivory,
            ),
          ),
        ),
        RoundIconButton(
          icon: Icons.close,
          onPressed: () => Navigator.of(context).pop(),
          tooltip: l.close,
        ),
      ],
    );
    final language = <Widget>[
      _label(context, l.language),
      Row(
        children: [
          for (final (i, (code, name)) in appLanguages.indexed) ...[
            if (i > 0) SizedBox(width: context.s(8)),
            Expanded(
              child: _choice(
                context,
                name,
                locale.languageCode == code,
                () => ref.read(localeProvider.notifier).set(Locale(code)),
              ),
            ),
          ],
        ],
      ),
    ];
    final sound = <Widget>[
      _label(context, l.sound),
      Row(
        children: [
          Expanded(
            child: _choice(context, l.soundOn, !muted, () {
              ref.read(mutedProvider.notifier).set(false);
              ref.read(audioProvider).play(Sfx.click);
            }, icon: Icons.volume_up),
          ),
          SizedBox(width: context.s(10)),
          Expanded(
            child: _choice(
              context,
              l.soundOff,
              muted,
              () => ref.read(mutedProvider.notifier).set(true),
              icon: Icons.volume_off,
            ),
          ),
        ],
      ),
    ];
    final effects = <Widget>[
      _label(context, l.effects, icon: Icons.lock_rounded),
      Row(
        children: [
          Expanded(
            child: _choice(context, l.effectsFull, !lite, () async {
              // Locked: the code is asked for on every change.
              if (await askSettingsPin(context)) {
                ref.read(liteModeProvider.notifier).setManual(false);
              }
            }, icon: Icons.auto_awesome_rounded),
          ),
          SizedBox(width: context.s(10)),
          Expanded(
            child: _choice(context, l.effectsLight, lite, () async {
              if (await askSettingsPin(context)) {
                ref.read(liteModeProvider.notifier).setManual(true);
              }
            }, icon: Icons.bolt_rounded),
          ),
        ],
      ),
    ];
    final card = Container(
      padding: EdgeInsets.all(context.s(14)),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(context.s(18)),
        border: Border.all(
          color: const Color(0x33FFF8E9),
          width: context.s(1.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.eco, color: GirColors.leafBright, size: context.s(30)),
          SizedBox(width: context.s(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.conservationTitle,
                  style: TextStyle(
                    fontSize: context.s(17),
                    fontWeight: FontWeight.w700,
                    color: GirColors.ivory,
                  ),
                ),
                SizedBox(height: context.s(2)),
                Text(
                  l.conservationBody,
                  style: TextStyle(
                    fontSize: context.s(14),
                    height: 1.3,
                    color: GirColors.ivory.withValues(alpha: .86),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final staff = <Widget>[
      // Leaving the app is for staff: it asks for the code.
      GirButton(
        label: l.exitApp,
        icon: Icons.lock_rounded,
        style: GirButtonStyle.glass,
        compact: true,
        expand: true,
        onPressed: () async {
          if (await askSettingsPin(context)) KioskPlatform.quit();
        },
      ),
      const _RemoveLockButton(),
    ];
    gap(double v) => SizedBox(height: context.s(v));
    if (wide) {
      return FrostedPanel(
        maxWidth: 760,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            gap(8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...language,
                      gap(10),
                      ...sound,
                      gap(10),
                      ...staff,
                    ],
                  ),
                ),
                SizedBox(width: context.s(18)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [...effects, gap(12), card],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return FrostedPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          gap(12),
          ...language,
          gap(14),
          ...sound,
          gap(14),
          ...effects,
          gap(16),
          card,
          gap(14),
          ...staff,
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String t, {IconData? icon}) => Padding(
    padding: EdgeInsets.only(bottom: context.s(6)),
    child: Row(
      children: [
        Text(
          t,
          style: TextStyle(
            fontSize: context.s(15),
            fontWeight: FontWeight.w700,
            color: GirColors.sandstone,
          ),
        ),
        if (icon != null) ...[
          SizedBox(width: context.s(6)),
          Icon(icon, size: context.s(15), color: GirColors.sandstone),
        ],
      ],
    ),
  );

  Widget _choice(
    BuildContext context,
    String label,
    bool on,
    VoidCallback onTap, {
    IconData? icon,
  }) => GirButton(
    label: label,
    icon: icon,
    onPressed: onTap,
    style: on ? GirButtonStyle.gold : GirButtonStyle.glass,
    expand: true,
    compact: true,
  );
}

/// Shown only on a kiosk with the full screen lock: lets staff remove it (with
/// the code), which is needed before the app can be uninstalled.
class _RemoveLockButton extends StatefulWidget {
  const _RemoveLockButton();
  @override
  State<_RemoveLockButton> createState() => _RemoveLockButtonState();
}

class _RemoveLockButtonState extends State<_RemoveLockButton> {
  late final Future<bool> _owner = KioskPlatform.isDeviceOwner();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _owner,
    builder: (context, owner) {
      if (owner.data != true) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(top: context.s(8)),
        child: GirButton(
          label: AppLocalizations.of(context).removeLock,
          icon: Icons.lock_open_rounded,
          style: GirButtonStyle.glass,
          compact: true,
          expand: true,
          onPressed: () async {
            if (await askSettingsPin(context)) KioskPlatform.releaseDevice();
          },
        ),
      );
    },
  );
}
