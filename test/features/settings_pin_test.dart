import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/app/providers.dart';
import 'package:gir_puzzle/core/perf/perf.dart';
import 'package:gir_puzzle/core/utilities/scale.dart';
import 'package:gir_puzzle/features/settings/settings_sheet.dart';
import 'package:gir_puzzle/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Display effects" (Full / Light) is locked behind a code.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> open(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    late ProviderContainer c;
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: Builder(
          builder: (context) {
            c = ProviderScope.containerOf(context);
            return MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scale(
                factor: 1,
                child: Material(
                  child: Builder(
                    builder: (ctx) => TextButton(
                      onPressed: () => showSettingsSheet(ctx),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pump(const Duration(milliseconds: 600));
    return c;
  }

  Future<void> type(WidgetTester t, String digits) async {
    for (final d in digits.split('')) {
      await t.tap(find.text(d));
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.pump(const Duration(milliseconds: 600));
  }

  testWidgets('choosing Light asks for the code first; nothing changes yet', (
    t,
  ) async {
    final c = await open(t);
    expect(c.read(liteModeProvider), isFalse);
    await t.tap(find.text('Light'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Enter code'), findsOneWidget);
    expect(c.read(liteModeProvider), isFalse);
  });

  testWidgets('a wrong code is refused and the mode stays', (t) async {
    final c = await open(t);
    await t.tap(find.text('Light'));
    await t.pump(const Duration(milliseconds: 600));
    await type(t, '123456');
    expect(find.text('Wrong code, try again'), findsOneWidget);
    expect(find.text('Enter code'), findsOneWidget); // still asking
    expect(c.read(liteModeProvider), isFalse);
  });

  testWidgets('the right code applies Light, then Full needs it again', (
    t,
  ) async {
    final c = await open(t);
    await t.tap(find.text('Light'));
    await t.pump(const Duration(milliseconds: 600));
    await type(t, '578319');
    expect(find.text('Enter code'), findsNothing);
    expect(c.read(liteModeProvider), isTrue);
    // A manual choice stops the automatic switch from overriding it.
    expect(c.read(liteModeProvider.notifier).manual, isTrue);

    await t.tap(find.text('Full'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Enter code'), findsOneWidget);
    expect(c.read(liteModeProvider), isTrue);
    await type(t, '578319');
    expect(c.read(liteModeProvider), isFalse);
  });

  testWidgets('closing the code popup changes nothing', (t) async {
    final c = await open(t);
    await t.tap(find.text('Light'));
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.byIcon(Icons.close).last);
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Enter code'), findsNothing);
    expect(c.read(liteModeProvider), isFalse);
  });

  group('Exit app', () {
    var quits = 0;
    setUp(() {
      quits = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('gir_puzzle/kiosk'), (
            call,
          ) async {
            if (call.method == 'quit') quits++;
            return null;
          });
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('gir_puzzle/kiosk'),
            null,
          );
    });

    Future<void> tapExit(WidgetTester t) async {
      await t.ensureVisible(find.text('Exit app'));
      await t.tap(find.text('Exit app'));
      await t.pump(const Duration(milliseconds: 600));
    }

    testWidgets('asks for the code and does not quit before it', (t) async {
      await open(t);
      await tapExit(t);
      expect(find.text('Enter code'), findsOneWidget);
      expect(
        find.text('Enter the 6-digit code to change this.'),
        findsOneWidget,
      );
      expect(quits, 0);
    });

    testWidgets('a wrong code does not quit', (t) async {
      await open(t);
      await tapExit(t);
      await type(t, '123456');
      expect(find.text('Wrong code, try again'), findsOneWidget);
      expect(quits, 0);
    });

    testWidgets('the old 4-digit code no longer works', (t) async {
      await open(t);
      await tapExit(t);
      await type(t, '9104');
      expect(quits, 0);
    });

    testWidgets('the right code quits the app', (t) async {
      await open(t);
      await tapExit(t);
      await type(t, '578319');
      expect(quits, 1);
    });
  });

  group('Kiosk lock', () {
    var owner = false;
    final calls = <String>[];
    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('gir_puzzle/kiosk'), (
            call,
          ) async {
            calls.add(call.method);
            return call.method == 'isDeviceOwner' ? owner : null;
          });
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('gir_puzzle/kiosk'),
            null,
          );
    });

    testWidgets('no "remove lock" button on an ordinary device', (t) async {
      owner = false;
      await open(t);
      expect(find.text('Remove kiosk lock'), findsNothing);
    });

    testWidgets('on a locked kiosk it needs the code', (t) async {
      owner = true;
      await open(t);
      await t.pump(const Duration(milliseconds: 100)); // the device answers
      await t.ensureVisible(find.text('Remove kiosk lock'));
      await t.tap(find.text('Remove kiosk lock'));
      await t.pump(const Duration(milliseconds: 600));
      await type(t, '111111');
      expect(calls, isNot(contains('release')));
      await type(t, '578319');
      expect(calls, contains('release'));
    });
  });
}
