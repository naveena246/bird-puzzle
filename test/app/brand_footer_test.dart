import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/app.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/core/constants/kiosk_constants.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The maker's line stays at the bottom centre: start screen, popups, the
/// chooser and a game.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the footer is on every screen and over popups', (t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: const GirPuzzleApp(),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    void check(String where) {
      final line = find.text(KioskDefaults.footerLine);
      expect(line, findsOneWidget, reason: where);
      final r = t.getRect(line);
      expect(r.center.dx, closeTo(432 / 2, 1), reason: where);
      expect(r.bottom, inInclusiveRange(768 - 14, 768), reason: where);
    }

    await settle();
    check('start screen');
    await t.tap(find.byIcon(Icons.settings_rounded));
    await settle();
    check('settings popup');
    await t.tap(find.byIcon(Icons.close).first);
    await settle();
    await t.tap(find.text('Start Exploring'));
    await settle();
    check('chooser');
    // The Play button sits above the line, not under it.
    expect(
      t.getRect(find.text('Play')).bottom,
      lessThan(t.getRect(find.text(KioskDefaults.footerLine)).top),
    );
    await t.tap(find.text('Play'));
    await settle();
    check('a game');
    expect(t.takeException(), isNull);
  });
}
