import 'package:flutter/widgets.dart';

import '../core/difficulty.dart';
import '../data/models/wildlife.dart';
import '../l10n/gen/app_localizations.dart';

enum GameCategory { picture, wildlife, creative }

/// Everything a game needs to start. Games never read global state for their
/// configuration so replay / next-puzzle / restart are just new args.
class GameArgs {
  const GameArgs({
    required this.difficulty,
    required this.sceneIndex,
    required this.round,
    required this.wildlife,
    this.pieces,
  });
  final Difficulty difficulty;
  final int sceneIndex;
  final int round;
  final WildlifeData wildlife;

  /// Optional explicit jigsaw piece count (overrides the difficulty preset).
  final int? pieces;

  Scene get scene => wildlife.scenes[sceneIndex % wildlife.scenes.length];
  int get seed =>
      round * 7919 + sceneIndex * 131 + difficulty.index * 17 + (pieces ?? 0);

  String get key => '$sceneIndex-${difficulty.name}-${pieces ?? 0}-$round';
}

class GameDef {
  const GameDef({
    required this.id,
    required this.category,
    required this.builder,
    this.usesPicture = false,
    this.hasPieceCounts = false,
    this.needsArt = false,
    this.hasHint = true,
  });
  final int id;
  final GameCategory category;
  final Widget Function(GameArgs args) builder;

  /// Whether the setup drawer offers picture selection.
  final bool usesPicture;

  /// Whether the setup drawer offers explicit jigsaw piece counts.
  final bool hasPieceCounts;

  /// True while this game's watercolour artwork is unavailable; the hub then
  /// shows a "coming soon" card instead of starting the game.
  final bool needsArt;

  /// Whether the game reacts to the hold-to-peek hint. The drag-and-match
  /// games have no picture to peek at, so they hide the hint button instead of
  /// showing one that does nothing (and, on Expert, spends a hint on nothing).
  final bool hasHint;

  String title(AppLocalizations l) => [
    l.game1Title,
    l.game2Title,
    l.game3Title,
    l.game4Title,
    l.game5Title,
    l.game6Title,
    l.game7Title,
    l.game8Title,
    l.game9Title,
    l.game10Title,
    l.game11Title,
    l.game12Title,
    l.game13Title,
    l.game14Title,
  ][id - 1];

  String how(AppLocalizations l) => [
    l.game1How,
    l.game2How,
    l.game3How,
    l.game4How,
    l.game5How,
    l.game6How,
    l.game7How,
    l.game8How,
    l.game9How,
    l.game10How,
    l.game11How,
    l.game12How,
    l.game13How,
    l.game14How,
  ][id - 1];
}

extension DifficultyL10n on Difficulty {
  String label(AppLocalizations l) => switch (this) {
    Difficulty.beginner => l.diffBeginner,
    Difficulty.easy => l.diffEasy,
    Difficulty.medium => l.diffMedium,
    Difficulty.advanced => l.diffAdvanced,
    Difficulty.expert => l.diffExpert,
  };
}
