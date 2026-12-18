import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gir_puzzle/app/app.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/core/audio/audio_service.dart';
import 'package:gir_puzzle/features/hub/hub_screen.dart';
import 'package:gir_puzzle/shared/controllers/game_session.dart';
import 'package:gir_puzzle/shared/widgets/brand_logo.dart';
import 'package:gir_puzzle/features/welcome/welcome_screen.dart';
import 'package:gir_puzzle/games/registry.dart';
import 'package:gir_puzzle/shared/widgets/game_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app runs on two kiosks, one portrait (1080 x 1920) and one landscape
/// (1920 x 1080). Every screen must lay out, without overflow, in both, and in
/// a few other shapes (tablets, a phone on its side).
///
/// To look at the result, set `GIR_SHOTS` to a folder: each screen is also
/// saved there as a PNG.
const _sizes = <String, Size>{
  'portrait': Size(1080, 1920),
  'landscape': Size(1920, 1080),
  'tablet_portrait': Size(800, 1280),
  'tablet_landscape': Size(1280, 800),
  'phone_landscape': Size(844, 390),
  'phone_portrait': Size(390, 844),
};

final _shots = Platform.environment['GIR_SHOTS'];
final _boundary = GlobalKey();

/// No sound in a layout test (there is no audio plugin to talk to).
class _SilentAudio extends AudioService {
  @override
  Future<void> play(Sfx sfx) async {}
  @override
  Future<void> playAnimal(String? file) async {}
  @override
  Future<void> startAmbient() async {}
  @override
  Future<void> setMuted(bool value) async {}
  @override
  Future<void> dispose() async {}
}

Future<void> _loadFonts() async {
  const families = {
    'Jost': ['Jost-Regular'],
    'Baloo': ['BalooLatin-Regular', 'BalooLatin-Bold'],
    'BalooGu': ['BalooGujarati-Regular', 'BalooGujarati-Bold'],
    'BalooHi': ['Baloo2-Regular', 'Baloo2-Bold'],
    'NotoGu': ['NotoSansGujarati-Regular', 'NotoSansGujarati-Bold'],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      final bytes = File('assets/fonts/$f.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

Future<void> _boot(WidgetTester t, Size size, {String locale = 'en'}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // The bundle remembers the first test's (finished) load; start afresh.
  rootBundle.evict('assets/data/wildlife.json');
  SharedPreferences.setMockInitialValues({
    'locale': locale,
    'muted': true,
    'idleSeconds': 100000,
  });
  final prefs = await SharedPreferences.getInstance();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        audioProvider.overrideWith((ref) => _SilentAudio()),
      ],
      child: RepaintBoundary(key: _boundary, child: const GirPuzzleApp()),
    ),
  );
  await _settle(t);
}

/// Lets fades finish and decoded images arrive.
Future<void> _settle(WidgetTester t, {Finder? until}) async {
  for (var i = 0; i < 12; i++) {
    if (i >= 4 && (until == null || until.evaluate().isNotEmpty)) break;
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await t.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _go(WidgetTester t, String path) async {
  final here = find.byType(WelcomeScreen).evaluate().isNotEmpty
      ? find.byType(WelcomeScreen)
      : find.byType(HubScreen).evaluate().isNotEmpty
      ? find.byType(HubScreen)
      : find.byType(GameShell);
  GoRouter.of(t.element(here.first)).go(path);
  await _settle(
    t,
    until: path.startsWith('/play') ? find.byType(GameShell) : null,
  );
}

Future<void> _shot(WidgetTester t, String name) async {
  final dir = _shots;
  if (dir == null) return;
  await t.runAsync(() async {
    final b =
        _boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 0.5);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  for (final e in _sizes.entries) {
    final tag = e.key;
    final size = e.value;

    testWidgets('$tag: welcome and game chooser', (t) async {
      await _boot(t, size);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(t.takeException(), isNull);
      await _shot(t, '$tag-welcome');

      await _go(t, '/hub');
      expect(find.byType(HubScreen), findsOneWidget);
      expect(t.takeException(), isNull);
      await _shot(t, '$tag-hub-deck');

      // The list and tile views of the chooser.
      for (final (icon, name) in [
        (Icons.view_list_rounded, 'list'),
        (Icons.grid_view_rounded, 'tile'),
      ]) {
        final f = find.byIcon(icon);
        if (f.evaluate().isEmpty) continue;
        await t.tap(f.first);
        await _settle(t);
        expect(t.takeException(), isNull, reason: '$tag hub $name');
        await _shot(t, '$tag-hub-$name');
      }
    });

    // Popups are sized for tall screens first; they must fit a wide one too.
    testWidgets('$tag: popups', (t) async {
      await _boot(t, size);
      await _go(t, '/play/1');
      Future<void> look(String name) async {
        await _settle(t);
        expect(t.takeException(), isNull, reason: '$tag $name');
        await _shot(t, '$tag-popup-$name');
      }

      // Settings, then the code pad it asks for.
      await t.tap(find.byType(BrandLogo).first);
      await look('settings');
      await t.tap(find.text('Light'));
      await look('pin');
      await t.tapAt(const Offset(2, 2));
      await _settle(t);
      await t.tapAt(const Offset(2, 2));
      await _settle(t);

      // The set-up drawer (pictures and levels).
      await t.tap(find.byIcon(Icons.tune_rounded).first);
      await look('setup');
      await t.tapAt(const Offset(2, 2));
      await _settle(t);

      // The "well done" popup.
      final c = ProviderScope.containerOf(t.element(find.byType(GameShell)));
      c.read(gameSessionProvider.notifier).complete();
      await look('welldone');
    });

    for (final g in allGames) {
      testWidgets('$tag: game ${g.id}', (t) async {
        await _boot(t, size);
        await _go(t, '/play/${g.id}');
        expect(find.byType(GameShell), findsOneWidget);
        expect(t.takeException(), isNull, reason: '$tag game ${g.id}');
        await _shot(t, '$tag-game${g.id.toString().padLeft(2, '0')}');
      });
    }
  }
}
