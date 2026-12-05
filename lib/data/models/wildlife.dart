import 'package:flutter/painting.dart' show Locale;

/// A string available in English and Gujarati, and in Hindi when provided.
class L10nText {
  const L10nText(this.en, this.gu, [this.hi]);
  final String en;
  final String gu;
  final String? hi;

  /// The text for [l]; Hindi falls back to English if it is missing.
  String of(Locale l) => switch (l.languageCode) {
    'gu' => gu,
    'hi' => hi ?? en,
    _ => en,
  };

  factory L10nText.fromJson(
    Map<String, dynamic> j,
    String enKey,
    String guKey, [
    String? hiKey,
  ]) => L10nText(
    j[enKey] as String,
    j[guKey] as String,
    hiKey == null ? null : j[hiKey] as String?,
  );
}

enum Habitat { woodland, grassland, scrub, rocky, water }

class Footprint {
  const Footprint(this.kind, this.tip);
  final String kind; // bigCat, cat, hoof, canid, bird, primate, reptile
  final L10nText tip;
}

class Animal {
  const Animal({
    required this.id,
    required this.name,
    required this.scientific,
    required this.description,
    required this.habitats,
    required this.diet,
    required this.mainFood,
    required this.facts,
    required this.footprint,
    required this.sound,
    required this.verified,
  });

  final String id;
  final L10nText name;
  final String scientific;
  final L10nText description;
  final Set<Habitat> habitats;
  final Set<String> diet; // every food id the animal really eats
  /// The one food the Feeding game gives this animal (its staple diet).
  final String mainFood;
  final List<L10nText> facts;
  final Footprint footprint;
  final String? sound; // file under assets/audio, if any
  final bool verified;

  factory Animal.fromJson(Map<String, dynamic> j) => Animal(
    id: j['id'] as String,
    name: L10nText.fromJson(j, 'en', 'gu', 'hi'),
    scientific: j['scientific'] as String,
    description: L10nText.fromJson(j, 'descEn', 'descGu', 'descHi'),
    habitats: {
      for (final h in (j['habitats'] as List))
        Habitat.values.byName(h as String),
    },
    diet: {for (final d in (j['diet'] as List)) d as String},
    mainFood: j['mainFood'] as String,
    facts: [
      for (final f in (j['facts'] as List))
        L10nText.fromJson(f as Map<String, dynamic>, 'en', 'gu', 'hi'),
    ],
    footprint: Footprint(
      (j['footprint'] as Map)['kind'] as String,
      L10nText.fromJson(
        j['footprint'] as Map<String, dynamic>,
        'tipEn',
        'tipGu',
        'tipHi',
      ),
    ),
    sound: j['sound'] as String?,
    verified: j['verified'] as bool? ?? false,
  );
}

class Food {
  const Food(this.id, this.name);
  final String id;
  final L10nText name;
}

class Scene {
  const Scene({
    required this.id,
    required this.asset,
    required this.name,
    required this.animalIds,
    this.facts = const [],
  });
  final String id;
  final String asset;
  final L10nText name;

  /// Animals in the painting that have full data (facts, art). May be empty.
  final List<String> animalIds;

  /// The painting's own facts, for pictures whose animals are not in the
  /// animal list. When empty, the facts come from [animalIds].
  final List<L10nText> facts;
}

class WildlifeData {
  const WildlifeData({
    required this.animals,
    required this.foods,
    required this.scenes,
  });
  final List<Animal> animals;
  final List<Food> foods;
  final List<Scene> scenes;

  Animal animal(String id) => animals.firstWhere((a) => a.id == id);
  Food food(String id) => foods.firstWhere((f) => f.id == id);

  factory WildlifeData.fromJson(Map<String, dynamic> j) => WildlifeData(
    animals: [
      for (final a in (j['animals'] as List))
        Animal.fromJson(a as Map<String, dynamic>),
    ],
    foods: [
      for (final f in (j['foods'] as List))
        Food(
          (f as Map)['id'] as String,
          L10nText.fromJson(f as Map<String, dynamic>, 'en', 'gu', 'hi'),
        ),
    ],
    scenes: [
      for (final s in (j['scenes'] as List))
        Scene(
          id: (s as Map)['id'] as String,
          asset: s['asset'] as String,
          name: L10nText.fromJson(s as Map<String, dynamic>, 'en', 'gu', 'hi'),
          animalIds: [for (final a in (s['animals'] as List)) a as String],
          facts: [
            for (final f in (s['facts'] as List? ?? const []))
              L10nText.fromJson(f as Map<String, dynamic>, 'en', 'gu', 'hi'),
          ],
        ),
    ],
  );
}
