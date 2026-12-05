import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/utilities/scale.dart';
import 'package:gir_puzzle/features/game_completion/celebration.dart';
import 'package:gir_puzzle/features/game_completion/completion_overlay.dart';
import 'package:gir_puzzle/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Locale locale, CompletionOverlay overlay) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scale(factor: 1, child: overlay),
);

void main() {
  testWidgets('is short: a message and Done; no replay unless asked for', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      _host(const Locale('en'), CompletionOverlay(onExit: () {})),
    );
    await t.pump(const Duration(milliseconds: 700));
    expect(find.text('Well done, explorer!'), findsOneWidget);
    expect(
      find.text('Now head to the next part of the exhibition.'),
      findsOneWidget,
    );
    expect(find.text('Done'), findsOneWidget);
    // Nothing that invites another round on the same game.
    expect(find.text('Next puzzle'), findsNothing);
    expect(find.text('Play again'), findsNothing);
    expect(find.text('Back to games'), findsNothing);
    expect(find.text('Did you know?'), findsNothing);
    expect(t.takeException(), isNull);
    // Let the countdown finish so no timer is left running.
    await t.pump(const Duration(seconds: 11));
  });

  testWidgets('tapping Done leaves immediately, once', (t) async {
    var exits = 0;
    await t.pumpWidget(
      _host(const Locale('en'), CompletionOverlay(onExit: () => exits++)),
    );
    await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.text('Done'));
    await t.pump();
    expect(exits, 1);
    // The timer running out afterwards must not leave a second time.
    await t.pump(const Duration(seconds: 11));
    expect(exits, 1);
  });

  testWidgets('returns by itself when the countdown ends', (t) async {
    var exits = 0;
    await t.pumpWidget(
      _host(
        const Locale('en'),
        CompletionOverlay(
          onExit: () => exits++,
          exitAfter: const Duration(seconds: 4),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Back to the games in 4s'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(exits, 0);
    expect(find.text('Back to the games in 2s'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    expect(exits, 1);
  });

  testWidgets('a finished game gets confetti and a trophy', (t) async {
    await t.pumpWidget(
      _host(const Locale('en'), CompletionOverlay(onExit: () {})),
    );
    await t.pump(const Duration(seconds: 2));
    expect(find.byType(CelebrationConfetti), findsNWidgets(2));
    expect(find.byType(CelebrationTrophy), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(t.takeException(), isNull);
    // The celebration never gets in the way of the buttons.
    expect(find.text('Done').hitTestable(), findsOneWidget);
    await t.pump(const Duration(seconds: 11));
  });

  testWidgets('time up is not celebrated', (t) async {
    await t.pumpWidget(
      _host(
        const Locale('en'),
        CompletionOverlay(
          onExit: () {},
          celebrate: false,
          icon: Icons.timer_outlined,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 700));
    expect(find.byType(CelebrationConfetti), findsNothing);
    expect(find.byType(CelebrationTrophy), findsNothing);
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    await t.pump(const Duration(seconds: 11));
  });

  for (final loc in ['gu', 'hi']) {
    testWidgets('fits in $loc without overflow', (t) async {
      t.view.physicalSize = const Size(390, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_host(Locale(loc), CompletionOverlay(onExit: () {})));
      await t.pump(const Duration(milliseconds: 700));
      // A bare test app lacks the Cupertino fallback the real app adds, so
      // Flutter warns about the locale. Ignore only that; any overflow fails.
      final error = t.takeException();
      expect(
        error == null || '$error'.contains('is not supported by all of its'),
        isTrue,
        reason: '$error',
      );
      await t.pump(const Duration(seconds: 11));
    });
  }

  testWidgets('replay button appears when asked for and replays once', (
    t,
  ) async {
    var exits = 0, replays = 0;
    await t.pumpWidget(
      _host(
        const Locale('en'),
        CompletionOverlay(onExit: () => exits++, onReplay: () => replays++),
      ),
    );
    await t.pump(const Duration(milliseconds: 700));
    expect(find.text('Play again'), findsOneWidget);
    await t.tap(find.text('Play again'));
    await t.pump();
    expect(replays, 1);
    // The countdown running out afterwards must not also leave.
    await t.pump(const Duration(seconds: 11));
    expect(exits, 0);
  });
}
