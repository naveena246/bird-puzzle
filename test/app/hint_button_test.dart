import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/data/models/wildlife.dart';
import 'package:gir_puzzle/games/registry.dart';
import 'package:gir_puzzle/l10n/gen/app_localizations.dart';
import 'package:gir_puzzle/shared/widgets/game_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The hold-to-peek hint button is shown only in games that react to it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final data = WildlifeData.fromJson(
    jsonDecode(File('assets/data/wildlife.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  Future<void> open(WidgetTester t, int id) async {
    t.view.physicalSize = const Size(430, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Material(
            child: GameShell(
              def: gameById(id),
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
  }

  // Match the Shadow, Track the Footprints, Find My Home, Feeding Time,
  // Know My Name: nothing to peek at.
  for (final id in [8, 9, 10, 12, 13]) {
    testWidgets('game $id has no hint button', (t) async {
      expect(gameById(id).hasHint, isFalse);
      await open(t, id);
      expect(find.byIcon(Icons.visibility_rounded), findsNothing);
      // The other three buttons are still there.
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
      expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    });
  }

  for (final id in [1, 2, 3, 4, 5, 6, 7, 11, 14]) {
    testWidgets('game $id keeps its hint button', (t) async {
      expect(gameById(id).hasHint, isTrue);
      await open(t, id);
      expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
    });
  }
}
