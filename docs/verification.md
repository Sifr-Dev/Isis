# Verification

**English** | [العربية](ar/verification.md)

This page records what was actually built and executed, on which host, and what
remains unverified. Nothing here is inferred from configuration.

## Host

- Arch Linux, x86_64. No macOS host, no Xcode, no iOS simulator.
- OpenJDK 17.0.21.1.
- Gradle 9.6.0 through the project wrapper.
- Android command-line tools with platform 37.2, build tools 37.0.0, and
  platform tools installed under `ANDROID_HOME`.
- Swift 6.4.3, installed by `ios/scripts/install-swift-linux.sh` for the portable
  package only.
- `adb` present, no device or emulator attached.

Builds were serialized through the shared build lock and no command was run
against a different checkout.

## Android

### Unit tests

```bash
ANDROID_HOME=/path/to/android-sdk JAVA_HOME=/usr/lib/jvm/java-17-openjdk \
  ./gradlew --no-daemon testDebugUnitTest
```

Result: `BUILD SUCCESSFUL`. 50 tests, 0 failures, across six classes:

| Class | Tests | What it covers |
| --- | --- | --- |
| `RegimenRepositoryTest` | 18 | Seeding, persistence, per-day completion, slot completion, course expiry, pruning, corrupt rows, timer state |
| `RegimenModelsTest` | 7 | Enum fallbacks, normalized reminder times, JSON round trips |
| `ReminderScheduleTest` | 8 | Next trigger, same-day rollover, DST gap and overlap, month boundary, timezone change |
| `ReminderContentTest` | 5 | Notification title and body for each slot and language |
| `NotificationScheduleTest` | 3 | Request codes and intent routing |
| `TimerMathTest` | 9 | Clamping, deadline arithmetic, pause and resume, extension, rounding, formatting |

The tests run on the JVM against a fake `KeyValueStore` and Android stubs. They
prove the repository and scheduling rules, not the Android framework.

### Debug APK

```bash
ANDROID_HOME=/path/to/android-sdk JAVA_HOME=/usr/lib/jvm/java-17-openjdk \
  ./gradlew --no-daemon assembleDebug
```

Result: `BUILD SUCCESSFUL`. Output:
`app/build/outputs/apk/debug/app-debug.apk`, about 20 MB. The build compiles
Kotlin, Compose resources, the manifest, and native packaging with no error.

### Android lint

```bash
./gradlew --no-daemon lintDebug
```

Result: `BUILD SUCCESSFUL`, 0 errors and 2 warnings:

1. `ObsoleteSdkInt` for `res/mipmap-anydpi-v26`, which is unnecessary at
   `minSdk 26`.
2. `UnusedResources` for `res/drawable/ic_launcher_isis.xml`.

`abortOnError = true` is enabled, so any new lint error fails the task.

### Release APK

```bash
./gradlew --no-daemon assembleRelease
```

Result: `BUILD SUCCESSFUL`, including R8 minification, resource shrinking, and
lint vital. Output:
`app/build/outputs/apk/release/app-release-unsigned.apk`, about 1.5 MB. The APK is
unsigned because no `keystore.properties` exists on the build host.

### Not verified on Android

- No APK was installed and no instrumented test was run. `adb devices` lists
  nothing.
- Notification delivery, exact-alarm permission prompts, Doze behaviour, the
  foreground service under battery optimization, reboot re-arming, and the
  notification action were not exercised at runtime.
- RTL rendering and text layout were not exercised at runtime.
- Release signing was not exercised.

## iOS

### Portable core

```bash
cd ios/IsisCore
../scripts/swift test
```

Result: 91 tests, 0 failures, in three bundles:

| Bundle | Tests | What it covers |
| --- | --- | --- |
| `IsisDomainTests` | 50 | Models, catalog, drug-search parsing and URL construction, local dates, reminder content, reminder schedule, timer math |
| `IsisDataTests` | 26 | Repository keys, seeding, checklist, completion, pruning, reminder config, timer persistence, corrupt rows |
| `IsisThemeTests` | 15 | Palette contrast, type scaling, typography tokens |

This proves the platform-neutral domain, storage contract, and theme tokens. It
does not prove SwiftUI rendering, notifications, or app lifecycle behaviour.

### Not verified on iOS

- `xcodebuild` was not run. The host has no macOS, no Xcode, and no simulator.
  The 38 app unit and render tests and 8 UI tests in `ios/IsisTests` and
  `ios/IsisUITests` have not been executed here.
- The Xcode app target has not been compiled against an iOS SDK.
- Notification permission flow, notification delivery, Focus and Low Power
  behaviour, VoiceOver, haptics, and the lock-screen presentation were not
  exercised.
- No provisioning profile or signing team is configured.

## Localization review

The Arabic resources in `app/src/main/res/values-ar/strings.xml` and the typed
Arabic strings in `ios/IsisApp/Localization.swift` were read as Arabic, not
checked against the English line by line. They use Arabic sentence structure and
medical register, keep English clinical terms in parentheses only where that is
clearer, and are not transliterations.

The RTL path was checked statically. Android wraps the whole composition in
`LocalLayoutDirection.Rtl` for Arabic and uses `start` and `end` padding and
directional alignments. iOS sets
`.environment(\.layoutDirection, .rightToLeft)` on the first-run screen and the
main shell, including sheets. Neither app positions controls with absolute left
or right offsets, and the icons in use are non-directional.

The iOS `AppStringsTests` check that ten representative string pairs are
non-empty and that the Arabic differs from the English. This is a code review and
a string-level test, not a device rendering test. Arabic shaping, bidi ordering
of mixed Arabic and Latin text, and line breaking at large type sizes were not
verified on a device or simulator.

## What the test suite does not cover

- A real `SharedPreferences` file or a real iOS Application Support file. Both
  repositories are tested through an in-memory store with the same interface.
- `AlarmManager` or `UNUserNotificationCenter` behaviour. The scheduling
  arithmetic is tested directly; the platform delivery is not.
- The foreground service lifecycle, process death, and reboot.
- The Compose or SwiftUI view tree beyond compile-time checking. The iOS render
  tests exist but were not run here.
- Live OpenFDA and RxNorm responses. The parsers are tested against recorded
  shapes; the live endpoints were not called during verification.
- Arabic shaping, bidi ordering, and mixed-direction text on a device.

## CI

`.github/workflows/build-apk.yml` runs `assembleDebug`, `testDebugUnitTest`, and
`lintDebug` on every push and pull request. `.github/workflows/release.yml` runs
on `v*` tags and uploads unsigned release artifacts. `.github/workflows/ios.yml`
runs the portable core on Linux and the Xcode build and tests on a macOS
simulator. Those workflows are configuration; their results on the hosted
runners are not part of this verification.
