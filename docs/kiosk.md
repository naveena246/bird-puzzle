# Kiosk behaviour and OS lockdown

The app runs on two kiosk shapes: **1080 x 1920 px portrait (9:16)** and **1920 x 1080 px landscape (16:9)**.
Test new screens at both (`adb shell wm size 1080x1920` / `adb shell wm size 1920x1080` on an emulator;
`adb shell wm size reset` to undo). Layouts scale from the shorter side and switch to a wide layout when
width > height (see `TraySplit` / `BoardTray` in `lib/shared/widgets/board_tray.dart`).

## In the app (implemented)

| Behaviour | Implementation |
|---|---|
| Fullscreen | `KioskPlatform.enter()` (immersive sticky on Android); `window_manager` on Windows |
| Orientation | Manifest uses `fullUser`, so the app follows the device rotation. Fix each kiosk's orientation in Android (e.g. `adb shell settings put system accelerometer_rotation 0` and `adb shell settings put system user_rotation 0` for portrait, `1` for landscape) |
| Screen stays on | `FLAG_KEEP_SCREEN_ON` in `MainActivity.kt`, so the display never sleeps between visitors |
| Back button | Never closes the app. On the start screen it does nothing; on the game chooser it goes to the start screen; in a game it asks "Leave this game?" |
| Finish message | Short "Well done" popup: **Done** goes back to the game chooser (same view, filter and position), **Play again** replays the same game. Returns to the chooser by itself after `KioskDefaults.completionExit` (10 s). The emptied piece tray stays full size and says "All done!" |
| Celebration | A finished game gets confetti (a burst from behind the popup, two shots from the bottom corners, then a light shower) and a gold trophy (`celebration.dart`, drawn in code). Light mode uses fewer pieces. "Time's up" is not celebrated |
| Time limit | 1:30 per game on Beginner/Easy/Medium, 2:00 Advanced, 2:30 Expert; the jigsaw adds 8 s per piece over 16 (`DifficultyRules.timeLimit`). The timer chip counts down; at zero a "Time's up" popup offers Done or Play again |
| Idle reset | No timer on the start screen. 90 s (configurable) on the chooser and 30 s inside a game (`KioskDefaults.gameIdleTimeout`); shows a frosted countdown popup, then returns to the start screen. Open popups are removed with the screen |
| Activity | Any pointer-down and any drag count |
| Offline | No network use; all data bundled (no INTERNET permission) |
| Sound | The background music is `assets/audio/game_music.mp3` ("The Rafters Glow" by kaazoom, 17.7 s, supplied by the client). It starts with the app, fades in over 2.5 s and plays through every screen; the end blends into the start over 2.5 s so the loop has no gap or click (two players, equal-power crossfade in `AudioService`). Level is `_musicVolume` (.4). Effects play over it (no Android audio focus). One audio error never silences the kiosk for good |
| Settings lock | "Display effects" (Full / Light) asks for a 6-digit code on every change (`KioskDefaults.settingsPin`). Language and sound are not locked. It deters visitors; it is not real security |
| Maker's line | "POWERED BY BYTEOSAURUS \| © 2026" (`KioskDefaults.footerLine`) in spaced Jost capitals (soft white) at the bottom centre of every screen and over popups (`BrandFooter`). Not tappable. Font licence: `assets/fonts/OFL-Jost.txt` |
| Logo | The Gujarat Tourism logo (`assets/brand/gujarat_tourism_logo.png`, widget `BrandLogo`) sits in the top right corner of the start screen, the game chooser and every game, on a small white badge so it reads over the dark forest. The supplied image still carries a faint "cleanpng" watermark: replace the file with the official logo |
| Languages | Gujarati (default), English, Hindi |

## Outside the app (recommended, not tested here)

| Platform | Approach |
|---|---|
| Android | Screen pinning or Lock Task mode via a device-owner MDM; set as default launcher; disable status bar |
| Windows | Assigned Access (single-app kiosk) or custom shell; auto-start via scheduled task at logon; disable edge swipes and Task Manager via policy |

These OS-level steps have not been exercised on real hardware. The Android home and
recents buttons cannot be blocked by the app itself; use screen pinning or an MDM.

## Performance on weaker devices

- **No idle redraw.** The audio library used to request a new frame on every screen refresh while any sound played, so the music kept the whole app redrawing 45-60 times a second even when nothing moved. Position polling is switched off in `AudioService._newPlayer`; an idle chooser or game now draws no frames at all (measured on the emulator: 720 frames in 12 s before, 90 after, which is just the entry transition; idle jigsaw 540 before, 0 after).
- **Light mode** (`lib/core/perf/perf.dart`): popups and the dim layer lose the live blur, the glass is tinted instead, shadows shrink and fewer leaves drift. It switches on by itself when most frames miss ~20 ms for three 90-frame windows in a row (idle time is not counted), and can be set by hand in Settings > Display effects; a manual choice stops the automatic switch.
- Chooser rows, tiles and small buttons never use a live blur (it was the largest drawing cost: one blur per visible row).
- The forest backdrop paints its image with alpha directly instead of an `Opacity` layer and is cached as its own layer.
- Build with `--dart-define=FRAME_LOG=true` to print frame-time summaries to logcat (tag `flutter`); `AUTO_LITE=false` turns the automatic switch off and `START_LITE=true` starts in light mode, for measuring.

The emulator's graphics path costs about 20 ms per frame whatever is on screen, so it cannot show the effect of the blur and backdrop changes. Those need a real low-end device to confirm.

## Game clock and popups

The 1:30 game clock stops while a popup is open on top of the game (Settings, the Rotate & Arrange help, "Leave this game?", "Start a new puzzle?"), so reading one costs no game time. It is not the same as the idle timer, which keeps counting touches (see Idle).

## Start on power-on, and leaving the app (Android)

**Set up once on each kiosk:** open the Android settings, then Apps > Default apps > Home app, and choose **Gir Puzzle**. The app then opens by itself every time the device starts, and the Home gesture returns to it.

`BootReceiver` also tries to open the app on the boot signal. Android 10 and later block that unless "Display over other apps" is allowed, and on the Android 15 emulator it was blocked, so do not rely on it. The Home app setting is the tested route.

**To leave the app:** Settings (the logo) > **Exit app** > enter the code (`KioskDefaults.settingsPin`). If Gir Puzzle is the home app, Android's "Default home app" screen opens so staff can pick another one; otherwise the app just closes.

### Full lock: visitors cannot leave from any screen

The Home app setting above is not a lock: a visitor can still swipe to recent apps or the notification shade. For a real lock, make the app Android's **device owner**, once per kiosk:

1. Start from a freshly reset device with **no Google or other account** added.
2. Install the APK, turn on USB debugging, connect a computer and run:
   `adb shell dpm set-device-owner in.gujarat.tourism.gir_puzzle/gujarat.tourism.gir_puzzle.KioskAdminReceiver`
3. Open the app. It locks itself, and sets itself as the home screen, so no Home app setting is needed.

While locked there is no Home, recent apps, notification shade or power menu, safe mode is off, and the app returns after a restart.

- **Staff exit:** Settings > Exit app > code. The kiosk unlocks and Android settings open. Pressing Home returns to the app and locks it again, as does a restart.
- **Before uninstalling:** Settings > Remove kiosk lock > code. This gives up device ownership and opens "Default home app", where you choose the normal launcher. Without it the app cannot be uninstalled except by a factory reset.
- **After setup, turn USB debugging off.**
- **Tested** on the Android 15 emulator: Home, recent apps, swipe up, notification shade, Back and a long power press did not leave the app; it came back locked after a restart. Not yet tried on real kiosk hardware.
- **Keep the signing key.** Updates install over a locked kiosk only if signed with the same key. The project still signs with this computer's debug key.
