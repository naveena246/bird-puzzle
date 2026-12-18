import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/core/difficulty.dart';
import 'package:gir_puzzle/data/models/wildlife.dart';
import 'package:gir_puzzle/games/build_animal/build_animal_game.dart';
import 'package:gir_puzzle/games/common/birds.dart';
import 'package:gir_puzzle/games/game_def.dart';
import 'package:gir_puzzle/l10n/gen/app_localizations.dart';
import 'package:gir_puzzle/shared/widgets/tray.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Build the Animal opens for every animal at every difficulty (including the
/// very wide crocodile at Expert), shows the animal's name and a tray of pieces.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final data = WildlifeData.fromJson(
    jsonDecode(File('assets/data/wildlife.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  // The first round that picks each animal, per difficulty.
  final cases = <(Difficulty, int, String)>[];
  for (final d in Difficulty.values) {
    final seen = <String>{};
    for (var round = 0; round < 80 && seen.length < birds.length; round++) {
      final a = GameArgs(
        difficulty: d,
        sceneIndex: 0,
        round: round,
        wildlife: data,
      );
      final id = birds[(a.seed ~/ 7) % birds.length].id;
      if (seen.add(id)) cases.add((d, round, id));
    }
  }

  for (final (d, round, id) in cases) {
    testWidgets('$id at ${d.name}', (t) async {
      t.view.physicalSize = const Size(1080, 1920);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final args = GameArgs(
        difficulty: d,
        sceneIndex: 0,
        round: round,
        wildlife: data,
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Material(child: BuildAnimalGame(args)),
          ),
        ),
      );
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      expect(
        find.text(birdById(id).name.of(const Locale('en'))),
        findsOneWidget,
      );
      expect(find.byType(PagedTray), findsOneWidget);
    });
  }
}
