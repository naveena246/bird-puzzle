import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/engines/matching/matching_engine.dart';

void main() {
  MatchingEngine make() => MatchingEngine(
    draggables: ['a', 'b', 'c'],
    targets: ['a', 'b', 'c', 'x'],
    accepts: (d, t) => d == t,
    seed: 5,
  );

  test('correct drop is accepted and recorded', () {
    final e = make();
    expect(e.tryPlace('a', 'a'), isTrue);
    expect(e.placement['a'], 'a');
    expect(e.loose, isNot(contains('a')));
    expect(e.progress, 1);
  });

  test('wrong drop is rejected, counted, and leaves the item loose', () {
    final e = make();
    expect(e.tryPlace('a', 'b'), isFalse);
    expect(e.mistakes, 1);
    expect(e.moves, 1);
    expect(e.loose, contains('a'));
  });

  test('unknown target and double placement are ignored', () {
    final e = make();
    expect(e.tryPlace('a', 'nowhere'), isFalse);
    expect(e.moves, 0);
    e.tryPlace('a', 'a');
    expect(e.tryPlace('a', 'a'), isFalse);
  });

  test('completes only when every required item is placed; distractors stay optional', () {
    final e = MatchingEngine(
      draggables: ['a', 'b', 'junk'],
      required: {'a', 'b'},
      targets: ['x', 'y'],
      accepts: (d, t) => (d == 'a' && t == 'x') || (d == 'b' && t == 'y'),
    );
    expect(e.isComplete, isFalse);
    e.tryPlace('a', 'x');
    expect(e.isComplete, isFalse);
    e.tryPlace('b', 'y');
    expect(e.isComplete, isTrue);
    expect(e.loose, ['junk']);
  });

  test('a target may hold several items (many-to-one games)', () {
    final e = MatchingEngine(
      draggables: ['p', 'q'],
      targets: ['home'],
      accepts: (d, t) => true,
    );
    e.tryPlace('p', 'home');
    e.tryPlace('q', 'home');
    expect(e.placedOn('home').toSet(), {'p', 'q'});
    expect(e.isComplete, isTrue);
  });

  test('tray order is shuffled deterministically per seed', () {
    final a = MatchingEngine(
      draggables: List.generate(8, (i) => '$i'),
      targets: const [],
      accepts: (_, _) => true,
      seed: 3,
    );
    final b = MatchingEngine(
      draggables: List.generate(8, (i) => '$i'),
      targets: const [],
      accepts: (_, _) => true,
      seed: 3,
    );
    expect(a.draggables, b.draggables);
  });
}
