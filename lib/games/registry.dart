import '../games/classic_jigsaw/jigsaw_game.dart';
import 'build_animal/build_animal_game.dart';
import 'double_trouble/double_game.dart';
import 'forest_builder/forest_game.dart';
import 'matching/matching_games.dart';
import 'missing_pieces/missing_game.dart';
import 'tangram/tangram_game.dart';
import 'tile_swap/swap_game.dart';
import 'game_def.dart';

/// Every playable game. Order is the order shown on the hub.
final List<GameDef> allGames = [
  GameDef(
    id: 1,
    category: GameCategory.picture,
    usesPicture: true,
    hasPieceCounts: true,
    builder: (a) => JigsawGame(a),
  ),
  GameDef(
    id: 2,
    category: GameCategory.picture,
    usesPicture: true,
    builder: (a) => SwapGame(a, mode: SwapMode.tile),
  ),
  GameDef(
    id: 3,
    category: GameCategory.picture,
    usesPicture: true,
    builder: (a) => SwapGame(a, mode: SwapMode.strip),
  ),
  GameDef(
    id: 4,
    category: GameCategory.picture,
    usesPicture: true,
    builder: (a) => SwapGame(a, mode: SwapMode.rotate),
  ),
  GameDef(
    id: 5,
    category: GameCategory.picture,
    usesPicture: true,
    builder: (a) => MissingGame(a),
  ),
  GameDef(
    id: 6,
    category: GameCategory.creative,
    builder: (a) => TangramGame(a),
  ),
  GameDef(
    id: 7,
    category: GameCategory.picture,
    usesPicture: true,
    builder: (a) => DoubleGame(a),
  ),
  GameDef(
    id: 8,
    category: GameCategory.wildlife,
    hasHint: false,
    builder: (a) => MatchGame(a, factory: shadowSetup),
  ),
  GameDef(
    id: 9,
    category: GameCategory.wildlife,
    hasHint: false,
    builder: (a) => MatchGame(a, factory: footprintSetup),
  ),
  GameDef(
    id: 10,
    category: GameCategory.wildlife,
    hasHint: false,
    builder: (a) => MatchGame(a, factory: homeSetup),
  ),
  GameDef(
    id: 11,
    category: GameCategory.creative,
    builder: (a) => BuildAnimalGame(a),
  ),
  GameDef(
    id: 12,
    category: GameCategory.wildlife,
    hasHint: false,
    builder: (a) => MatchGame(a, factory: feedingSetup),
  ),
  GameDef(
    id: 13,
    category: GameCategory.wildlife,
    hasHint: false,
    builder: (a) => MatchGame(a, factory: nameSetup),
  ),
  GameDef(
    id: 14,
    category: GameCategory.creative,
    builder: (a) => ForestGame(a),
  ),
];

GameDef gameById(int id) => allGames.firstWhere((g) => g.id == id);
