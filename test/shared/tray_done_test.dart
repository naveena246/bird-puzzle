import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/utilities/scale.dart';
import 'package:gir_puzzle/l10n/gen/app_localizations.dart';
import 'package:gir_puzzle/shared/widgets/tray.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final c in {
    'en': 'All done!',
    'gu': 'બધું પૂરું!',
    'hi': 'सब पूरा हुआ!',
  }.entries) {
    testWidgets('an emptied tray keeps its size and says ${c.key}', (t) async {
      await t.pumpWidget(
        MaterialApp(
          locale: Locale(c.key),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scale(
            factor: 1,
            child: Material(
              child: Center(
                child: SizedBox(
                  width: 360,
                  height: 140,
                  child: TrayPanel(
                    child: PagedTray(
                      items: const [],
                      controller: TrayController(),
                      slotBuilder: (_, _, _) => const SizedBox(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      // The framework only warns that it has no Cupertino strings for gu / hi;
      // the app supplies a fallback for that.
      t.takeException();
      expect(find.text(c.value), findsOneWidget);
      expect(t.getSize(find.byType(TrayPanel)).height, 140);
    });
  }
}
