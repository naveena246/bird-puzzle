# Temporary assets

All 14 games are playable. The artist's painted art is wired in for most of them; the rest still use the old code-drawn painters.

## Painted art now in use

| Asset | Where | Used by |
|---|---|---|
| Hub card faces: crops of the four full-resolution bundled paintings with each game's motif (tiles, strips, puzzle holes, wooden tangram pieces...) drawn in code, plus the animal / print / food cut-outs below. Card 1 has jigsaw marks over the lion painting | `game_faces.dart`, `hub_screen.dart` | Hub deck |
| Animal cut-outs (`assets/art/animals/*.png`: lion, leopard, chital, sambar, nilgai, hyena, jackal, langur, mugger, peafowl) | `AnimalFigure` (silhouettes are the same art, filled flat); game 11 cuts the same painting into pieces on a grid | Games 8, 10, 11, 12, 13, 14 |
| Footprints (`assets/art/props/print_*.png`: lion, leopard, deer, hyena) | `FootprintFigure` | Game 9 (only animals with painted prints are offered) |
| Food (`assets/art/props/food_*.png`: prey (deer), grass, leaves, fruit (apple), carrion (bone), seeds, fish, smallPrey (mouse)) | `FoodFigure` | Game 12 |
| Habitats | Crops of the four bundled paintings (`habitatCrop`) | Game 10 |
| Gir forest scene (`assets/art/scenes/forest_scene.jpg`): sky and hills, tree line, golden meadow, river | `forest_game.dart` (zones follow its bands) | Game 14 |

The cut-outs and props were extracted from the artist's asset sheet by background removal, so they are small (about 150-300 px). Ask the artist for the individual transparent PNGs to replace them.

## Still code-drawn (needs artist assets)

| Game | What is still placeholder | Needed from the artist |
|---|---|---|
| 6 Wildlife Tangram | Flat geometric figures and plain brown pieces | Tangram figure outlines for each animal; wooden piece textures |
| 14 Build the Gir Forest | The trees, bushes and rocks are still flat vector shapes (the scene and the animals are painted) | Transparent tree, bush and rock cut-outs in the same watercolour style |
| 9 | Birds, primates and reptiles have no footprint art | Footprints for peafowl, langur, mugger |

The old painters (`animal_art.dart`, `props_art.dart`, `scenery_art.dart`) can be deleted once the replacements above are wired in.

## Other temporary items

| Asset | Why temporary | Replace with |
|---|---|---|
| Mascot | Code-drawn lion | Final character art |
| Sound effects | The tap, snap, wrong and finish sounds are synthesised placeholders | Licensed or commissioned audio |
| Background music | `game_music.mp3` was supplied by the client; confirm its licence covers a public exhibit | Written licence terms on file |
| Gujarati text | Needs native proofreading | Reviewed strings |
