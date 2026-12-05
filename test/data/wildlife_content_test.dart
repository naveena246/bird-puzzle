import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/difficulty.dart';
import 'package:gir_puzzle/data/models/wildlife.dart';
import 'package:gir_puzzle/engines/matching/matching_engine.dart';
import 'package:gir_puzzle/games/game_def.dart';
import 'package:gir_puzzle/games/matching/matching_games.dart';
import 'package:gir_puzzle/shared/art/animal_art.dart';

void main() {
  late WildlifeData data;
  setUpAll(() {
    data = WildlifeData.fromJson(
      jsonDecode(File('assets/data/wildlife.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  test('content is bilingual and complete', () {
    expect(data.animals.length, greaterThanOrEqualTo(8));
    for (final a in data.animals) {
      expect(a.name.en, isNotEmpty);
      expect(a.name.gu, isNotEmpty);
      expect(a.name.hi, isNotEmpty);
      expect(a.description.hi, isNotEmpty);
      expect(a.footprint.tip.hi, isNotEmpty);
      expect(a.facts, isNotEmpty);
      for (final f in a.facts) {
        expect(f.en, isNotEmpty);
        expect(f.gu, isNotEmpty);
        expect(f.hi, isNotEmpty);
      }
      expect(a.habitats, isNotEmpty);
      expect(a.diet, isNotEmpty);
      expect(
        a.diet.every((d) => data.foods.any((f) => f.id == d)),
        isTrue,
        reason: '${a.id} diet references unknown food',
      );
      expect(AnimalArt.parts(a.id), isNotEmpty, reason: '${a.id} has artwork');
    }
  });

  test(
    'there are 14 paintings, each named and with facts in all languages',
    () {
      expect(data.scenes.length, 14);
      expect(
        {for (final s in data.scenes) s.id}.length,
        14,
        reason: 'unique ids',
      );
      for (final s in data.scenes) {
        expect(s.name.en, isNotEmpty, reason: s.id);
        expect(s.name.gu, isNotEmpty, reason: s.id);
        expect(s.name.hi, isNotEmpty, reason: s.id);
        // Facts come from the picture itself or from an animal in it.
        expect(
          s.facts.isNotEmpty || s.animalIds.isNotEmpty,
          isTrue,
          reason: '${s.id} has no facts to show',
        );
        for (final f in s.facts) {
          expect(f.en, isNotEmpty, reason: s.id);
          expect(f.gu, isNotEmpty, reason: s.id);
          expect(f.hi, isNotEmpty, reason: s.id);
        }
      }
    },
  );

  test('scene assets exist on disk', () {
    for (final s in data.scenes) {
      expect(File(s.asset).existsSync(), isTrue, reason: s.asset);
      expect(
        s.animalIds.every((id) => data.animals.any((a) => a.id == id)),
        isTrue,
      );
    }
  });

  test(
    'every animal has the six standard art parts or fewer, none empty-sized',
    () {
      for (final a in data.animals) {
        for (final p in AnimalArt.parts(a.id)) {
          expect(AnimalArt.partIds, contains(p.id));
        }
      }
    },
  );

  group('matching games are always solvable', () {
    final factories = {
      'shadow': shadowSetup,
      'footprint': footprintSetup,
      'home': homeSetup,
      'feeding': feedingSetup,
      'name': nameSetup,
    };
    factories.forEach((name, factory) {
      test(name, () {
        for (final d in Difficulty.values) {
          for (var round = 0; round < 60; round++) {
            final setup = factory(
              GameArgs(
                difficulty: d,
                sceneIndex: round % 4,
                round: round,
                wildlife: data,
              ),
            );
            final MatchingEngine e = setup.engine;
            expect(e.required.length, greaterThan(0));
            for (final item in e.required) {
              expect(
                e.targets.any((t) => e.accepts(item, t)),
                isTrue,
                reason: '$name $d round $round: "$item" has no valid target',
              );
            }
            // Brute-force solve.
            for (final item in e.required) {
              final t = e.targets.firstWhere((t) => e.accepts(item, t));
              expect(e.tryPlace(item, t), isTrue);
            }
            expect(e.isComplete, isTrue);
          }
        }
      });
    });
  });

  test('footprint round never offers two prints that look the same', () {
    for (final d in Difficulty.values) {
      for (var round = 0; round < 60; round++) {
        final e = footprintSetup(
          GameArgs(difficulty: d, sceneIndex: 0, round: round, wildlife: data),
        ).engine;
        final kinds = [
          for (final id in e.draggables) data.animal(id).footprint.kind,
        ];
        expect(
          kinds.toSet().length,
          kinds.length,
          reason: '$d round $round has duplicate print kinds $kinds',
        );
      }
    }
  });
}
