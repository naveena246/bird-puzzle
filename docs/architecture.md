# Architecture

| Layer | Path | Role |
|---|---|---|
| Entry | `lib/main.dart` | Enters kiosk mode, loads `SharedPreferences`, runs `GirPuzzleApp` |
| App | `lib/app/` | Router (`/`, `/hub`, `/play/:id`), providers, localisation delegates |
| Games | `lib/games/` | Registry (`registry.dart`), `GameDef`, one folder per game |
| Engines | `lib/engines/` | Pure-Dart logic: jigsaw, grid, matching, object placement |
| Features | `lib/features/` | Welcome, hub, settings, completion overlay |
| Shared | `lib/shared/` | `GameShell`, drag layer, tray, art painters, buttons, kiosk frame |
| Data | `assets/` + `wildlife_content` | Local JSON, no network |

## Key mechanisms

| Mechanism | Detail |
|---|---|
| Providers | Riverpod 3: `wildlifeProvider`, `audioProvider`, `localeProvider` (default `gu`), `mutedProvider`, `idleSecondsProvider` (90) |
| Drag layer | `DragHost` / `DragSource` / `DragSession` / `DropOutcome` on `GestureBinding.pointerRouter`; settle animation anchored at `target - lift` |
| Tray | `PagedTray` with `TrayController.centerOf` for return-to-slot |
| Scaling | `Scale` InheritedWidget, `context.s(x)`, inside `KioskFrame` |
| Idle | `IdlePolicy` (pure, tested) + `KioskIdleWatcher`; any pointer-down or drag counts as activity |
| Art | Code-drawn `Part`/`Shape`/`Brush`, `AnimalPainter`, `HabitatArt`, `FootprintPainter`, `FoodPainter`, scenery painters |

Engines hold no Flutter dependencies, which is why they are unit-tested directly (`test/engines/`).
