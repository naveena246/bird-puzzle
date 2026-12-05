import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/app.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/core/reliability/circuit_breaker.dart';
import 'package:gir_puzzle/core/reliability/healing.dart';
import 'package:gir_puzzle/core/reliability/reliability.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a thing that fails three times in five minutes is rested', () {
    var now = DateTime(2026);
    final b = CircuitBreaker(now: () => now);
    expect(b.fail('game 1'), isFalse);
    expect(b.fail('game 1'), isFalse);
    expect(b.fail('game 2'), isFalse); // counted separately
    expect(b.fail('game 1'), isTrue);
    expect(b.isOpen('game 1'), isTrue);
    expect(b.isOpen('game 2'), isFalse);
    now = now.add(const Duration(minutes: 11));
    expect(b.isOpen('game 1'), isFalse);
  });

  test('failures far apart never rest anything', () {
    var now = DateTime(2026);
    final b = CircuitBreaker(now: () => now);
    for (var i = 0; i < 10; i++) {
      expect(b.fail('x'), isFalse);
      now = now.add(const Duration(minutes: 6));
    }
  });

  test('damaged settings are removed, good ones kept', () async {
    SharedPreferences.setMockInitialValues({
      'locale': 42,
      'muted': true,
      'idleSeconds': -5,
    });
    final p = await SharedPreferences.getInstance();
    expect(await repairSettings(p), ['locale', 'idleSeconds']);
    expect(p.getBool('muted'), isTrue);
    expect(p.get('locale'), isNull);
  });

  testWidgets('a failing screen is rebuilt, a failing game is rested', (
    t,
  ) async {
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
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    await settle();
    await t.tap(find.text('Start Exploring'));
    await settle();
    await t.tap(find.text('Play'));
    await settle();
    final c = ProviderScope.containerOf(t.element(find.byType(GirPuzzleApp)));
    Future<void> breakIt() async {
      Reliability.instance.reportBroken();
      await settle();
    }

    await breakIt();
    expect(c.read(healProvider), 1);
    expect(find.text('Classic Jigsaw'), findsWidgets); // rebuilt, still here
    await breakIt();
    await breakIt();
    // Third time: back to the chooser, and the game now says it is resting.
    expect(find.text('Choose a Game'), findsOneWidget);
    await t.tap(find.text('Play'));
    await settle();
    expect(
      find.text('This game is taking a short rest. Please try another one.'),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('idle start screen is refreshed after hours, not mid-use', (
    t,
  ) async {
    var resting = false;
    late ProviderContainer c;
    await t.pumpWidget(
      ProviderScope(
        child: Builder(
          builder: (context) {
            c = ProviderScope.containerOf(context);
            return Directionality(
              textDirection: TextDirection.ltr,
              child: Maintenance(
                isResting: () => resting,
                onMemoryPressure: () {},
                refreshEvery: const Duration(minutes: 30),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      ),
    );
    await t.pump(const Duration(hours: 1));
    expect(c.read(healProvider), 0); // someone is using it
    resting = true;
    await t.pump(const Duration(minutes: 1));
    expect(c.read(healProvider), 1);
    await t.pump(const Duration(minutes: 20));
    expect(c.read(healProvider), 1); // not again straight away
  });
}
