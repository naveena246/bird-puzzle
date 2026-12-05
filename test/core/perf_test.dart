import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/perf/perf.dart';
import 'package:gir_puzzle/core/utilities/scale.dart';
import 'package:gir_puzzle/shared/widgets/frosted.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('SlowFrameJudge', () {
    test('a smooth device never goes light', () {
      final j = SlowFrameJudge();
      for (var i = 0; i < 20; i++) {
        expect(j.add(List.filled(90, 9.0)), isFalse);
      }
    });

    test('goes light after three bad windows in a row', () {
      final j = SlowFrameJudge();
      expect(j.add(List.filled(90, 40.0)), isFalse);
      expect(j.add(List.filled(90, 40.0)), isFalse);
      expect(j.add(List.filled(90, 40.0)), isTrue);
    });

    test('one good window resets the count', () {
      final j = SlowFrameJudge();
      j.add(List.filled(90, 40.0));
      j.add(List.filled(90, 40.0));
      j.add(List.filled(90, 8.0));
      expect(j.add(List.filled(90, 40.0)), isFalse);
      expect(j.add(List.filled(90, 40.0)), isFalse);
      expect(j.add(List.filled(90, 40.0)), isTrue);
    });

    test('a few slow frames (a transition) do not count', () {
      final j = SlowFrameJudge();
      for (var i = 0; i < 10; i++) {
        final w = [...List.filled(65, 9.0), ...List.filled(25, 50.0)];
        // 25 of 90 is under a third.
        expect(j.add(w), isFalse);
      }
    });

    test('works on frames that arrive in small batches', () {
      final j = SlowFrameJudge();
      var went = false;
      for (var i = 0; i < 300; i++) {
        went = j.add([40.0]) || went;
      }
      expect(went, isTrue);
    });
  });

  group('light mode drops the live blur', () {
    Widget host(bool lite) => MaterialApp(
      home: Scale(
        factor: 1,
        child: PerfScope(
          lite: lite,
          child: const Material(
            child: Stack(
              children: [
                FrostedBackdrop(),
                Center(child: FrostedPanel(child: Text('x'))),
              ],
            ),
          ),
        ),
      ),
    );

    testWidgets('full: popup and backdrop blur what is behind them', (t) async {
      await t.pumpWidget(host(false));
      expect(find.byType(BackdropFilter), findsNWidgets(2));
    });

    testWidgets('light: no blur at all, text still shown', (t) async {
      await t.pumpWidget(host(true));
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('x'), findsOneWidget);
    });
  });
}
