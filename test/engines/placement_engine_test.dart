import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/engines/object_placement/placement_engine.dart';

void main() {
  ObjectPlacementEngine make() => ObjectPlacementEngine(
    items: const [
      PlaceItem('t1', 'tree'),
      PlaceItem('t2', 'tree'),
      PlaceItem('lion', 'lion'),
    ],
    spots: [
      PlaceSpot(
        's1',
        'tree',
        const Offset(.2, .4),
        const Rect.fromLTRB(0, .2, 1, .6),
      ),
      PlaceSpot(
        's2',
        'tree',
        const Offset(.8, .4),
        const Rect.fromLTRB(0, .2, 1, .6),
      ),
      PlaceSpot.circle('s3', 'lion', const Offset(.5, .8), .1),
    ],
  );

  test('item lands on the nearest free spot of its own group', () {
    final e = make();
    final s = e.tryPlace('t1', const Offset(.75, .45));
    expect(s?.id, 's2');
    final s2 = e.tryPlace('t2', const Offset(.75, .45));
    expect(s2?.id, 's1', reason: 's2 is taken, the other tree spot is used');
  });

  test('wrong group or outside area is rejected', () {
    final e = make();
    expect(e.tryPlace('lion', const Offset(.2, .4)), isNull);
    expect(e.tryPlace('t1', const Offset(.5, .9)), isNull);
    expect(e.mistakes, 2);
    expect(e.progress, 0);
  });

  test('completion and loose list', () {
    final e = make();
    e.tryPlace('t1', const Offset(.2, .4));
    e.tryPlace('t2', const Offset(.8, .4));
    expect(e.loose.map((i) => i.id), ['lion']);
    expect(e.isComplete, isFalse);
    e.tryPlace('lion', const Offset(.52, .78));
    expect(e.isComplete, isTrue);
  });

  test('a placed item cannot be placed twice', () {
    final e = make();
    e.tryPlace('lion', const Offset(.5, .8));
    expect(e.tryPlace('lion', const Offset(.5, .8)), isNull);
  });
}
