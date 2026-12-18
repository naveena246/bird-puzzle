import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/app.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/core/difficulty.dart';
import 'package:gir_puzzle/data/models/wildlife.dart';
import 'package:gir_puzzle/engines/image_puzzle/puzzle_image.dart';
import 'package:gir_puzzle/games/game_def.dart';
import 'package:gir_puzzle/games/registry.dart';
import 'package:gir_puzzle/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

Future<Widget> app({String? locale}) async {
  SharedPreferences.setMockInitialValues({'locale': ?locale});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    child: const GirPuzzleApp(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'launches straight to the welcome screen in Gujarati by default',
    (t) async {
      tester(t);
      await t.pumpWidget(await app());
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('ગીર પક્ષી ખોજ'), findsOneWidget);
      expect(find.text('Gir Bird Quest'), findsNothing);
    },
  );

  testWidgets('English can be selected and is remembered', (t) async {
    tester(t);
    await t.pumpWidget(await app(locale: 'en'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Gir Bird Quest'), findsOneWidget);
  });

  testWidgets('welcome → hub lists every game and opens a game', (t) async {
    tester(t);
    await t.pumpWidget(await app(locale: 'en'));
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.text('Start Exploring'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Choose a Game'), findsOneWidget);
    expect(allGames.length, 14);
    // Slider shows the focused game's title; the next arrow moves on.
    expect(find.text('Classic Jigsaw'), findsOneWidget);
    await t.tap(find.byIcon(Icons.chevron_right_rounded));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Tile Swap'), findsOneWidget);
    await t.tap(find.text('Play'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Tile Swap'), findsWidgets);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
  });

  test('every ARB key is translated into Gujarati and Hindi', () {
    final en =
        jsonDecode(readFile('lib/l10n/app_en.arb')) as Map<String, dynamic>;
    final keys = en.keys.where((k) => !k.startsWith('@'));
    for (final lang in ['gu', 'hi']) {
      final tr = jsonDecode(
        readFile('lib/l10n/app_$lang.arb'),
      ) as Map<String, dynamic>;
      for (final k in keys) {
        expect(tr.containsKey(k), isTrue, reason: 'missing $lang: $k');
        expect((tr[k] as String).trim(), isNotEmpty);
        final ph = RegExp(r'\{(\w+)\}');
        expect(
          {for (final m in ph.allMatches(tr[k] as String)) m.group(1)},
          {for (final m in ph.allMatches(en[k] as String)) m.group(1)},
          reason: 'placeholders differ ($lang): $k',
        );
      }
    }
  });

  testWidgets('Hindi can be selected and uses Devanagari text', (t) async {
    tester(t);
    await t.pumpWidget(await app(locale: 'hi'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('गिर पक्षी खोज'), findsOneWidget);
    expect(find.text('Gir Bird Quest'), findsNothing);
  });

  test(
    'all 14 games have unique ids, titles and instructions in both languages',
    () async {
      expect(
        {for (final g in allGames) g.id},
        {for (var i = 1; i <= 14; i++) i},
      );
      for (final loc in ['en', 'gu']) {
        final l = await AppLocalizations.delegate.load(Locale(loc));
        final titles = {for (final g in allGames) g.title(l)};
        expect(titles.length, 14, reason: loc);
        for (final g in allGames) {
          expect(g.how(l), isNotEmpty);
        }
      }
    },
  );

  // Every painting decodes, at its own size (never blown up past 1200 px).
  testWidgets('all 10 paintings decode at a sensible size', (t) async {
    final data = WildlifeData.fromJson(
      jsonDecode(readFile('assets/data/wildlife.json')) as Map<String, dynamic>,
    );
    await t.runAsync(() async {
      for (final scene in data.scenes) {
        final img = await decodePuzzleImage(scene.asset);
        expect(img.width, inInclusiveRange(600, 1200), reason: scene.asset);
        expect(img.height / img.width, closeTo(1.5, .02), reason: scene.asset);
        img.dispose();
      }
    });
  });

  // Every picture game works with every painting, not just the first.
  for (final g in allGames.where((g) => g.usesPicture)) {
    testWidgets('game ${g.id} builds on all 10 paintings', (t) async {
      tester(t);
      SharedPreferences.setMockInitialValues({'locale': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final data = WildlifeData.fromJson(
        jsonDecode(readFile('assets/data/wildlife.json'))
            as Map<String, dynamic>,
      );
      for (var i = 0; i < data.scenes.length; i++) {
        await t.pumpWidget(
          ProviderScope(
            overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Material(
                child: SizedBox(
                  width: 430,
                  height: 900,
                  child: _Host(
                    g.builder(
                      GameArgs(
                        difficulty: Difficulty.easy,
                        sceneIndex: i,
                        round: 1,
                        wildlife: data,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await t.pump(const Duration(milliseconds: 300));
        expect(
          t.takeException(),
          isNull,
          reason: 'game ${g.id}, painting ${data.scenes[i].id}',
        );
      }
    });
  }

  // Every game builds and runs at every difficulty without throwing.
  for (final g in allGames) {
    testWidgets('game ${g.id} builds at every difficulty', (t) async {
      tester(t);
      SharedPreferences.setMockInitialValues({'locale': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final data = WildlifeData.fromJson(
        jsonDecode(readFile('assets/data/wildlife.json'))
            as Map<String, dynamic>,
      );
      for (final d in Difficulty.values) {
        await t.pumpWidget(
          ProviderScope(
            overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Material(
                child: SizedBox(
                  width: 430,
                  height: 900,
                  child: Builder(
                    builder: (c) => _Host(
                      g.builder(
                        GameArgs(
                          difficulty: d,
                          sceneIndex: 0,
                          round: 1,
                          wildlife: data,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await t.pump(const Duration(milliseconds: 400));
        expect(t.takeException(), isNull, reason: 'game ${g.id} $d');
      }
    });
  }
}

class _Host extends StatelessWidget {
  const _Host(this.child);
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

String readFile(String p) => String.fromCharCodes(File(p).readAsBytesSync());
void tester(WidgetTester t) {
  t.view.physicalSize = const Size(430, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}
