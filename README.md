# ગીરની પઝલ | Gir Puzzle

Offline wildlife puzzle kiosk app for Gujarat Tourism (Sasan Gir). Flutter, runs on both portrait (1080x1920) and landscape (1920x1080) kiosks, Gujarati default with English.

## Status at a glance

| Item | State |
|---|---|
| 14 games on 3 engines | All implemented; 6 playable with the painted images, 8 gated as "coming soon" |
| `flutter analyze` | Clean |
| Unit and widget tests | 71 pass |
| Web release build | Succeeds, served and exercised with Playwright |
| Android APK | **Not built** — Gradle blocked by HTTP 429 from Maven Central in the sandbox |
| Windows build | **Not built** — not possible on the Linux sandbox |
| Content (`wildlife.json`) | All entries `verified: false` — needs expert review |
| Art | Watercolour only. Six picture games playable; eight games show a "coming soon" watercolour card until artwork arrives — see `docs/games.md` |

## Run

```
flutter pub get
flutter gen-l10n
flutter run -d chrome          # or an Android / Windows device
flutter test
flutter analyze
```

## Documentation

| File | Topic |
|---|---|
| `docs/architecture.md` | Layers, providers, routing, drag layer |
| `docs/design-system.md` | Palette tokens, scale, widgets |
| `docs/engines.md` | Image Puzzle, Matching, Object Placement engines |
| `docs/games.md` | The 14 games |
| `docs/difficulty.md` | Central difficulty system |
| `docs/assets.md` | Wildlife library, JSON content |
| `docs/localisation.md` | gu / en ARB workflow |
| `docs/kiosk.md` | Fullscreen, idle reset, OS lockdown |
| `docs/build.md` | Build procedures and what was verified |
| `docs/licences.md` | Dependencies and prior-art review |
| `docs/temporary-assets.md` | Placeholders to replace |
| `docs/unverified-content.md` | Content needing review |
| `docs/screenshots/` | Phone, tablet and kiosk captures of every game |

No emojis, WebView, Firebase, backend or ads. Nothing here has been committed, pushed or deployed.
