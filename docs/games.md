# Games

| # | Game | Category | Engine | Browser-verified |
|---|---|---|---|---|
| 1 | Classic Jigsaw | Picture | Jigsaw | Render, drag and snap |
| 2 | Tile Swap | Picture | Grid | Render, swap |
| 3 | Strip | Picture | Grid | Render |
| 4 | Rotate & Arrange | Picture | Grid | Render, tap-rotate |
| 5 | Missing Pieces | Picture | Grid | Render only |
| 6 | Wildlife Tangram | Creative | Placement | Render; engine and geometry tests |
| 7 | Double Trouble | Picture | Grid | Render only |
| 8 | Match the Shadow | Wildlife | Matching | Full solve to completion |
| 9 | Track the Footprints | Wildlife | Matching | Render |
| 10 | Find My Home | Wildlife | Matching | Render |
| 11 | Build the Animal | Creative | Placement | Render; engine tests |
| 12 | Feeding Time | Wildlife | Matching | Render; engine tests |
| 13 | Know My Name | Wildlife | Matching | Full solve to completion |
| 14 | Build the Gir Forest | Creative | Placement | Render; engine tests |

## Watercolour-only mode (current)

All code-drawn cartoon art has been removed from every screen. Games without painted art show a watercolour "coming soon" card (`lib/features/coming_soon/`) and are flagged `needsArt: true` in `lib/games/registry.dart`.

| Playable now (painted pictures only) | Coming soon (need watercolour art) |
|---|---|
| 1 Classic Jigsaw, 2 Tile Swap, 3 Strip, 4 Rotate & Arrange, 5 Missing Pieces, 7 Double Trouble | 6 Wildlife Tangram, 8 Match the Shadow, 9 Track the Footprints, 10 Find My Home, 11 Build the Animal, 12 Feeding Time, 13 Know My Name, 14 Build the Gir Forest |

To re-enable a game once its art exists, set `needsArt` to false (or remove it) in the registry. The table below describes the engines as originally verified, including the cartoon-based versions.

"Render" means the screen loaded correctly in Chrome at three sizes (`docs/screenshots/`). Drag-to-solve was only driven end to end for games 1, 2, 4, 8 and 13. The rest rely on engine unit tests and have not been played through in a browser.
