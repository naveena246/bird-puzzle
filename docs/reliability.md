# Self-healing

Everything is inside the APK, works offline, and needs no administrator setup (the optional kiosk lock in `kiosk.md` is separate).

| Failure | What happens | Where |
|---|---|---|
| A widget fails to build | A plain green patch for one frame, then that screen or game is rebuilt | `Reliability`, `GirPuzzleApp._heal` |
| The same game fails 3 times in 5 minutes | Back to the chooser; the game rests for 10 minutes | `CircuitBreaker` |
| Unhandled background error | Logged; the app carries on | `PlatformDispatcher.onError` |
| App freezes (Dart or Android main thread) | After 15 s without a heartbeat the watchdog (second process) puts up a recovery screen, ends the app and opens it again | `WatchdogService`, `ReviveActivity` |
| App crashes (Java/Kotlin) | Recorded, restarted through the recovery screen | `MainActivity`, `ReviveActivity` |
| 3 crashes or freezes in 5 minutes | Native safe-mode screen for 60 s, then another try | `SafeModeActivity` |
| Audio keeps failing | Players are thrown away and rebuilt after 1 minute | `AudioService` |
| Damaged saved settings | The bad value is dropped and the default used | `repairSettings` |
| Android reports low memory | Image cache emptied, lighter effects | `Maintenance` |
| Days of running | Image cache capped at 96 MB; idle start screen refreshed every 6 hours | `Maintenance` |
| Slow device | Light mode switches on | `PerfMonitor` |
| Visitor walks away | Existing idle reset | `KioskIdleWatcher` |

Android does not let an app that has already vanished reopen itself, so a crash in native engine code (no chance to react) only restarts if the app is the home screen or the kiosk is locked (`kiosk.md`).

Not covered: a frozen Android system, power cuts, the app being force-stopped, and restoring a half-finished puzzle after a restart (it returns to the start screen).

## Diagnostics

`adb pull /sdcard/Android/data/in.gujarat.tourism.gir_puzzle/files/diagnostics.log` (capped at 256 KB plus one older file). Also in logcat under `GirHealth`.

## Testing the recovery

Build a **test** APK with `--dart-define=FAULTS=true`, then:

`adb shell am start -n in.gujarat.tourism.gir_puzzle/gujarat.tourism.gir_puzzle.MainActivity --es fault <name>`

with `dartfreeze`, `nativefreeze`, `crash`, `build` (open a game first) or `async`. The shipped APK is built without the flag and ignores these.

## Measured on Android 15 emulators (5 December 2026)

| Injected fault | Result |
|---|---|
| Dart UI frozen | Back after 19-20 s |
| Android main thread frozen | Back after 35 s (the injection itself restarted the 30 s start-up allowance, so expect less in use) |
| Crash on the main thread | Back after 3 s |
| Third crash in 5 minutes | Safe mode, then the app again after 60 s |
| A game that fails to build | Rebuilt twice, rested on the third failure; the process never restarted |
| Unhandled background error | Logged, nothing else |
| 2 minutes untouched, then 40 s in the background | No false restart |
| About 3,600 random touches on the shipping build | One process throughout; memory 79 MB at start, 92-106 MB afterwards, not climbing |
| Fault request sent to the shipping build | Ignored |

Not done: a seven-day run, real hardware, low-end devices, native engine (C++) crashes.
