import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/kiosk_constants.dart';
import '../../core/theme/tokens.dart';
import '../../core/utilities/scale.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/frosted.dart';
import '../../shared/widgets/gir_button.dart';

/// Asks for the settings code in a frosted popup. Completes with true only
/// when the right code was entered.
Future<bool> askSettingsPin(BuildContext context) async {
  final ok = await showFrosted<bool>(context, builder: (_) => const PinPad());
  return ok == true;
}

class PinPad extends StatefulWidget {
  const PinPad({super.key, this.code = KioskDefaults.settingsPin});
  final String code;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _entered = '';
  bool _wrong = false;

  void _digit(String d) {
    if (_entered.length >= widget.code.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered += d;
      _wrong = false;
    });
    if (_entered.length == widget.code.length) {
      if (_entered == widget.code) {
        Navigator.of(context).pop(true);
      } else {
        HapticFeedback.mediumImpact();
        setState(() {
          _entered = '';
          _wrong = true;
        });
      }
    }
  }

  void _back() {
    if (_entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _wrong = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => Expanded(
      child: Padding(
        padding: EdgeInsets.all(context.s(4)),
        child: GirButton(
          label: label,
          icon: icon,
          onPressed: onTap ?? () => _digit(label),
          style: GirButtonStyle.glass,
          expand: true,
        ),
      ),
    );

    const wrongColor = Color(0xFFFF8A80);
    final size = MediaQuery.sizeOf(context);
    // Landscape: info on the left, keypad on the right, so all four key rows
    // stay on a wide, low screen.
    final wide = size.width > size.height * 1.05;
    final head = Row(
      children: [
        Icon(Icons.lock_rounded, color: GirColors.gold, size: context.s(26)),
        SizedBox(width: context.s(10)),
        Expanded(
          child: Text(
            l.pinTitle,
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
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
    final hint = Text(
      _wrong ? l.pinWrong : l.pinHint,
      style: TextStyle(
        fontSize: context.s(14),
        height: 1.3,
        color: _wrong ? wrongColor : GirColors.ivory.withValues(alpha: .8),
      ),
    );
    final dots = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < widget.code.length; i++)
          Container(
            width: context.s(16),
            height: context.s(16),
            margin: EdgeInsets.symmetric(horizontal: context.s(7)),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < _entered.length ? GirColors.gold : Colors.transparent,
              border: Border.all(
                color: _wrong
                    ? wrongColor
                    : GirColors.gold.withValues(alpha: .8),
                width: context.s(1.6),
              ),
            ),
          ),
      ],
    );
    final pad = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [key('1'), key('2'), key('3')]),
        Row(children: [key('4'), key('5'), key('6')]),
        Row(children: [key('7'), key('8'), key('9')]),
        Row(
          children: [
            const Spacer(),
            key('0'),
            key('', icon: Icons.backspace_outlined, onTap: _back),
          ],
        ),
      ],
    );
    if (wide) {
      return FrostedPanel(
        maxWidth: 640,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  head,
                  SizedBox(height: context.s(10)),
                  hint,
                  SizedBox(height: context.s(18)),
                  dots,
                ],
              ),
            ),
            SizedBox(width: context.s(22)),
            Expanded(child: pad),
          ],
        ),
      );
    }
    return FrostedPanel(
      maxWidth: 340,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          SizedBox(height: context.s(6)),
          hint,
          SizedBox(height: context.s(14)),
          dots,
          SizedBox(height: context.s(12)),
          pad,
        ],
      ),
    );
  }
}
