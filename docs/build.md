# Build procedures and verification

| Target | Command | Result |
|---|---|---|
| Analyze | `flutter analyze` | Clean |
| Tests | `flutter test` | 124 pass |
| Android APK | `flutter build apk --release` | Built, 57.9 MB, installed and run on an Android 15 emulator at 1080x1920 |
| Web | `flutter build web --release` | Builds; not the target platform |
| Windows | `flutter build windows --release` | Not attempted (needs Developer Mode and the Visual Studio C++ workload) |

## Android build

Requirements: Flutter 3.50.1, JDK 17, Android SDK (platform 36, build-tools 36.0.0 and 28.0.3),
and access to `services.gradle.org` / GitHub for the Gradle download.

```
set JAVA_HOME=...\jdk
set ANDROID_HOME=...\android-sdk
flutter pub get
flutter gen-l10n
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. Install with
`adb install -r app-release.apk`. minSdk 24 (Android 7), targetSdk 36. The app asks for no
permissions of its own (no internet).

**Signing:** the release build is currently signed with the standard Android *debug*
certificate (`CN=Android Debug`). That is fine for installing directly on your own devices, but
it is not suitable for Google Play, and an app signed with a different key later cannot be
installed over this one (uninstall first). To publish, create a keystore, add a `release`
signing config in `android/app/build.gradle.kts`, and keep the keystore and passwords outside
the repository.

## Verified on the emulator (release build)

- Cold start about 1 s; about 93 MB memory in use.
- 3,000 random taps and drags (Android `monkey`): no crashes or errors. A debug build took
  6,500 more with the same result.
- The background music keeps playing while sound effects play.
- Back button, screen-awake flag, orientation (`fullUser`, follows the device rotation), app name and launcher icon checked.

## Not verified

- Real kiosk hardware (only an emulator was used); performance on a low-end device.
- OS-level lockdown (home / recents buttons); see `kiosk.md`.
- Hindi and Gujarati translations (written without a native reviewer).
