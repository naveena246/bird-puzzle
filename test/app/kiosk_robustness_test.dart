import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/app.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/features/game_completion/completion_overlay.dart';
import 'package:gir_puzzle/shared/controllers/game_session.dart';
import 'package:gir_puzzle/shared/widgets/game_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _start(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 1920);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'locale': 'en',
    'muted': true,
    'idleSeconds': 15,
  });
  final prefs = await SharedPreferences.getInstance();
  await t.pumpWidget(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const GirPuzzleApp(),
    ),
  );
  await _wait(t, 600);
}

Future<void> _wait(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 100) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

ProviderContainer _session(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(GameShell).last));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a double tap on Done does not start a broken game', (t) async {
    await _start(t);
    await t.tap(find.text('Start Exploring'));
    await _wait(t, 600);
    await t.tap(find.text('Play'));
    await _wait(t, 800);

    _session(t).read(gameSessionProvider.notifier).complete();
    await _wait(t, 800);
    final done = t.getCenter(
      find.descendant(
        of: find.byType(CompletionOverlay),
        matching: find.text('Done'),
      ),
    );
    await t.tapAt(done);
    await _wait(t, 100);
    await t.tapAt(done);
    await _wait(t, 800);

    expect(find.byType(GameShell), findsNothing);
    expect(find.text('Choose a Game'), findsOneWidget);
  });

  testWidgets('a popup left open on the start screen closes itself', (t) async {
    await _start(t);
    await t.tap(find.byIcon(Icons.settings_rounded));
    await _wait(t, 600);
    expect(find.text('Settings'), findsOneWidget);

    // The idle clock reads the real time, so let real time pass it.
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 16)));
    await _wait(t, 1200);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('the last piece stops the clock at once', (t) async {
    final c = ProviderContainer();
    c.listen(gameSessionProvider, (_, _) {});
    c.read(gameSessionProvider.notifier)
      ..setTotal(3)
      ..setProgress(3);
    await t.pump(const Duration(seconds: 5));
    expect(c.read(gameSessionProvider).elapsed, Duration.zero);
    c.dispose();
  });
}
