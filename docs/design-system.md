# Design system

## Palette tokens (from the brief)

| Token | Hex |
|---|---|
| Forest deep | #284D37 |
| Leaf | #809B57 |
| Gold | #E8B653 |
| Terracotta | #BE7048 |
| Parchment | #F5E8CB |
| Bark | #614535 |
| Sand | #DFC9A1 |
| Moss | #68784A |
| Water | #6C9DAB |
| Cream | #FFF8E9 |

## Rules

| Area | Rule |
|---|---|
| Layout | Portrait and landscape; `KioskFrame` fills the window and scales from the shorter side; screens switch to a side-by-side layout when width > height; `context.s()` scales all sizes |
| Buttons | `GirButton`; labels in `FittedBox(scaleDown)` so Gujarati never truncates |
| Header | Back, `WoodSign` title, settings |
| Dock | Hint/peek (hold), setup, restart, next |
| Completion | Mascot, time, moves, "Did you know?" fact; never ranks or shames; no leaderboard |
| Mascot | Asiatic lion |
| Text | No emojis anywhere |

Known polish item: the Gujarati "setup" dock label renders very small after `FittedBox` shrinking and should be shortened.
