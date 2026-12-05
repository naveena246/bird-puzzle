import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/app.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Android's back button must never close the kiosk app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('back does not exit the app from the start or chooser screens', (
    t,
  ) async {
    t.view.physicalSize = const Size(430, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    // Record any request to close the app.
    var exitRequests = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exitRequests++;
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: const GirPuzzleApp(),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Start Exploring'), findsOneWidget);

    // Back on the start screen: nothing happens.
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 500));
    expect(exitRequests, 0, reason: 'back on the start screen closed the app');
    expect(find.text('Start Exploring'), findsOneWidget);

    // Into the chooser, then back: returns to the start screen.
    await t.tap(find.text('Start Exploring'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Choose a Game'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(exitRequests, 0, reason: 'back on the chooser closed the app');
    expect(find.text('Start Exploring'), findsOneWidget);
  });
}
