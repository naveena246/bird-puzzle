import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/difficulty.dart';
import 'package:gir_puzzle/data/models/wildlife.dart';
import 'package:gir_puzzle/games/game_def.dart';
import 'package:gir_puzzle/games/matching/matching_games.dart';

/// Every matching game must be completable for every seed and difficulty:
/// each required item has somewhere to go, the game finishes when each is
/// placed correctly, and a decoy is never accepted.
void main() {
  final data = WildlifeData.fromJson(
    jsonDecode(File('assets/data/wildlife.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  final games = <String, MatchFactory>{
    'shadow': shadowSetup,
    'footprints': footprintSetup,
    'home': homeSetup,
    'feeding': feedingSetup,
    'name': nameSetup,
  };

  for (final entry in games.entries) {
    test('${entry.key}: always solvable, decoys never accepted', () {
      for (final d in Difficulty.values) {
        for (var round = 0; round < 300; round++) {
          final args = GameArgs(
            difficulty: d,
            sceneIndex: round % data.scenes.length,
            round: round,
            wildlife: data,
          );
          final e = entry.value(args).engine;
          final why = '${entry.key} $d round $round';

          expect(e.required, isNotEmpty, reason: why);
          expect(e.targets, isNotEmpty, reason: why);
          expect(
            e.required.every(e.draggables.contains),
            isTrue,
            reason: '$why: a required item is not in the tray',
          );

          // Every required item has at least one target that takes it.
          for (final r in e.required) {
            expect(
              e.targets.any((t) => e.accepts(r, t)),
              isTrue,
              reason: '$why: "$r" has nowhere to go',
            );
          }
          // Decoys (in the tray but not required) fit nowhere.
          for (final x in e.draggables.where((x) => !e.required.contains(x))) {
            expect(
              e.targets.any((t) => e.accepts(x, t)),
              isFalse,
              reason: '$why: decoy "$x" is accepted somewhere',
            );
          }
          // Placing each required item on a target that takes it finishes.
          for (final r in e.required) {
            final t = e.targets.firstWhere((t) => e.accepts(r, t));
            expect(e.tryPlace(r, t), isTrue, reason: why);
          }
          expect(e.isComplete, isTrue, reason: why);
        }
      }
    });
  }

  test('there are never duplicate targets', () {
    for (final f in games.values) {
      for (final d in Difficulty.values) {
        for (var round = 0; round < 100; round++) {
          final e = f(
            GameArgs(
              difficulty: d,
              sceneIndex: 0,
              round: round,
              wildlife: data,
            ),
          ).engine;
          expect(e.targets.toSet().length, e.targets.length);
        }
      }
    }
  });

  test('feeding: every animal gets exactly one food, none is left hungry', () {
    for (final d in Difficulty.values) {
      for (var round = 0; round < 200; round++) {
        final e = feedingSetup(
          GameArgs(difficulty: d, sceneIndex: 0, round: round, wildlife: data),
        ).engine;
        // As many foods to place as animals, so the game cannot finish with
        // one animal fed several times and another not at all.
        expect(e.required.length, e.targets.length, reason: '$d $round');
        // Feed greedily, worst case: each food on the first animal taking it.
        for (final f in e.required) {
          final t = e.targets.firstWhere((t) => e.accepts(f, t));
          expect(e.tryPlace(f, t), isTrue);
        }
        expect(e.isComplete, isTrue);
        for (final t in e.targets) {
          expect(e.placedOn(t), isNotEmpty, reason: 'animal $t is hungry');
        }
      }
    }
  });

  test('feeding: each bird only takes its own food', () {
    for (final d in Difficulty.values) {
      for (var round = 0; round < 200; round++) {
        final e = feedingSetup(
          GameArgs(difficulty: d, sceneIndex: 0, round: round, wildlife: data),
        ).engine;
        for (final f in e.draggables) {
          for (final t in e.targets) {
            final own = feedingBirds.firstWhere((b) => b.id == t).food;
            expect(e.accepts(f, t), f == own, reason: '$f on $t');
          }
        }
      }
    }
  });
}
