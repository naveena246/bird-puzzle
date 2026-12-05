import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/app.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/data/models/wildlife.dart';
import 'package:gir_puzzle/games/registry.dart';
import 'package:gir_puzzle/l10n/gen/app_localizations.dart';
import 'package:gir_puzzle/shared/widgets/brand_logo.dart';
import 'package:gir_puzzle/shared/widgets/game_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// After the start screen, the Gujarat Tourism logo in the top right corner IS
/// the Settings button (there is no separate gear).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> app(WidgetTester t) async {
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
    await t.pump(const Duration(milliseconds: 600));
    return ProviderScope.containerOf(t.element(find.byType(GirPuzzleApp)));
  }

  testWidgets('start screen: logo is a plain badge next to its own buttons', (
    t,
  ) async {
    await app(t);
    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
  });

  testWidgets('chooser: logo opens Settings, no separate gear', (t) async {
    await app(t);
    await t.tap(find.text('Start Exploring'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Choose a Game'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsNothing);
    await t.tap(find.byType(BrandLogo));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('a game: logo opens Settings, no separate gear', (t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final data = WildlifeData.fromJson(
      jsonDecode(File('assets/data/wildlife.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Material(
            child: GameShell(
              def: gameById(2),
              wildlife: data,
              onHome: () {},
              onExit: () {},
            ),
          ),
        ),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.settings_rounded), findsNothing);
    await t.tap(find.byType(BrandLogo));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Settings'), findsOneWidget);
  });
}
