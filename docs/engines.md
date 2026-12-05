# Engines

| Engine | File | Used by |
|---|---|---|
| Image Puzzle: `JigsawEngine` | `lib/engines/jigsaw/` | Games 1 |
| Image Puzzle: grid engines | `TileSwapEngine`, `StripEngine`, `RotateEngine`, `MissingEngine`, `DoubleEngine` | Games 2, 3, 4, 5, 7 |
| Matching: `MatchingEngine` | `lib/engines/matching/` + `match_board.dart` | Games 8, 9, 10, 12, 13 |
| Object Placement: `ObjectPlacementEngine` | `lib/engines/object_placement/` | Games 6, 11, 14 |

## Behaviour

| Engine | Notes |
|---|---|
| Jigsaw | Procedural edges with shared geometry per neighbour pair; pieces rasterised; portrait transposition via `PuzzleGrid.portrait` |
| Grid | Pure index permutations; solved check per engine |
| Matching | Draggables, targets, an `accepts` closure, required vs distractor items, many-to-one targets; wrong drop flashes and returns |
| Placement | `PlaceItem` and `PlaceSpot` with group and area; an item snaps to the nearest free spot of the same group within tolerance |

Tangram figures are generated offline by `/home/claude/tools/tangram_gen.py` (random assembly with non-overlap verification) and emitted as `tangram_figures.dart`.
