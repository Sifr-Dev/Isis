<p align="center"><img src="assets/brand/product.svg" alt="Isis" width="64" height="64"></p>

# Isis

Isis keeps a personal medication and topical regimen on schedule. It is a daily
checklist, a bilingual drug-label reader, absorption and drying timers, and daily
reminders, built for Android 8.0 or newer and iOS 17 or newer in English and
Arabic with full right-to-left layout.

**English** | [العربية](README.ar.md)

> **Not medical advice.** Isis is not a medical device and does not diagnose,
> prescribe, or provide emergency care. Always follow your clinician and the
> official product label. Do not start, stop, or change a dose because of this
> app. For a medical emergency, contact local emergency services.

## What it does

- **Daily checklist.** Doses are grouped into morning, midday, evening, and
  before bed. Completion is tracked per day, and a course length can expire a
  medication automatically.
- **Bilingual interface.** Every screen switches between English and Arabic at
  runtime and mirrors its layout for Arabic. Drug names, doses, instructions,
  safety notes, and monograph summaries follow the selected language when the
  data exists.
- **Drug-label search.** A search reads public U.S. FDA structured product
  labeling and NIH/NLM RxNorm, shows the full label sections, and can add a
  result to the regimen. The bundled catalog and an Arabic brand-name map answer
  common queries without a network round trip.
- **Absorption and drying timers.** Preset and custom countdowns run from a
  wall-clock deadline, so a delayed tick, Doze, or process restart does not
  change the end time. Android keeps a foreground notification and a completion
  alarm; iOS schedules a local notification for the deadline.
- **Daily reminders.** Each slot has its own time and switch. Android uses exact
  alarms when the permission is granted and a doze-friendly inexact alarm
  otherwise. iOS uses a repeating calendar notification.
- **Material 3 on Android and SwiftUI on iOS.** Light, dark, and system themes,
  edge-to-edge layout, tabular countdown numerals, and 48 dp touch targets.
- **First-run notice.** A medical and privacy notice gates the app until it is
  accepted, and it can be reopened from Settings.

## What it stores, and where

The regimen, completion history, reminder times, language, theme, and timer
state are stored in the app's private storage on the device. Android uses
`SharedPreferences` and excludes the data from cloud backup and device transfer
through `data_extraction_rules.xml` and `full_backup_rules.xml`. iOS writes one
atomic JSON file in Application Support and marks it as excluded from backup.

There is no account, sign-in, analytics, advertising, telemetry, or cloud sync.
Nothing is uploaded.

The only network traffic is a drug-label search that you start yourself. The
search term is sent to `api.fda.gov` and, if the FDA has no result,
`rxnav.nlm.nih.gov`. No regimen data, identifier, or device information is
included in those requests. Search responses are not cached, and the app has no
background network activity.

## Build and run

### Android

The project builds with JDK 17 and the Android SDK. The build was verified on
Linux with OpenJDK 17.0.21.1 and the toolchain in the table below.

| Component | Version |
| --- | --- |
| Gradle | 9.6.0 (wrapper) |
| Android Gradle Plugin | 9.5.2 |
| Kotlin | 2.2.10 |
| Compose BOM | 2026.11.01 |
| compileSdk / targetSdk | 37.2 / 37 |
| minSdk | 26 |
| Build tools | 37.0.0 |

Point Gradle at an installed SDK with `ANDROID_HOME` or a `local.properties`
file (not committed):

```properties
sdk.dir=/path/to/android-sdk
```

Then run:

```bash
./gradlew testDebugUnitTest      # 50 JVM tests
./gradlew assembleDebug          # debug APK
./gradlew lintDebug              # Android lint
```

The debug APK is written to `app/build/outputs/apk/debug/app-debug.apk`. Install
it with `adb install -r app/build/outputs/apk/debug/app-debug.apk`.

`./gradlew assembleRelease` produces a minified, unsigned release APK. Release
signing is optional: create `keystore.properties` in the repository root with
`storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. The file is ignored
by Git.

### iOS

The SwiftUI app builds with Xcode 16 or newer and an iOS 17 SDK. The portable
core package has no Apple-only dependency and also builds with Swift 6 on Linux:

```bash
cd ios/IsisCore
swift test
```

The Xcode app target, its unit tests, and its UI tests require macOS. See
[docs/verification.md](docs/verification.md) for the exact commands and the
current evidence level.

## Platform status

| Area | Android | iOS |
| --- | --- | --- |
| Daily checklist and course expiry | Implemented | Implemented |
| English and Arabic with RTL layout | Implemented | Implemented |
| Drug-label search | Implemented | Implemented |
| Absorption and drying timers | Foreground service and exact alarm | Persisted deadline and local notification |
| Daily reminders | `AlarmManager`, re-armed on boot and timezone change | Repeating `UNCalendarNotificationTrigger` |
| Build verified on this machine | Yes: debug and release APK plus 50 JVM tests | Core package only; the app target is not built |
| Device verification | Not performed | Not performed |

The Android app is complete for its current scope and builds from the current
checkout. Its behaviour on a physical device has not been verified: notification
delivery, exact-alarm permission handling, foreground service survival, and RTL
rendering at runtime remain device checks.

The iOS app implements the same feature set in SwiftUI, but this machine has no
macOS and no Xcode, so the app target and its 38 unit tests and 8 UI tests have
not been built here. The portable `IsisCore` package is tested on Linux. iOS
also cannot hold an indefinite foreground countdown: the lock screen does not
tick seconds, and the completion alert is scheduled for the deadline.

## The label reader

The reader answers drug-label questions from public regulatory data. It searches
the bundled catalog, maps common Arabic brand names to English generic names,
queries OpenFDA, and falls back to RxNorm. It parses the structured sections of
the label: indications, dosage, contraindications, warnings, adverse reactions,
drug interactions, clinical pharmacology, and storage.

It does not scan a box, read a photograph, translate label prose, check
interactions, validate a dose, or make a recommendation. The Arabic summary for
a drug outside the built-in dictionary is a generated sentence naming the
generic molecule, not a translation of the English label. See
[docs/architecture.md](docs/architecture.md) for the endpoints and the exact
fields it reads.

## Limits

Isis does not check drug interactions, recommend a dose, adjust for kidney or
liver function, or replace a prescription. Reminder delivery is best-effort:
Doze, battery optimization, Focus modes, and vendor task killers can delay or
suppress a notification. There is no cloud backup, export, import, or
multi-device sync. The bundled catalog is a sample regimen, not a formulary.

The full list is in [docs/limits.md](docs/limits.md).

## Repository layout

```text
app/                       Android app (Kotlin, Jetpack Compose)
  src/main/java/com/isis/regimen/
    data/                  KeyValueStore seam and RegimenRepository
    model/                 Domain models and the bundled catalog
    network/               OpenFDA and RxNorm search
    notifications/         Channels, alarm scheduling, receivers
    timer/                 Foreground countdown service and timer math
    ui/                    Compose screens and Material 3 theme
  src/test/                JVM tests
ios/
  IsisApp/                 SwiftUI app target
  IsisCore/                Portable Swift package (domain, data, theme)
  IsisTests/               App unit and render tests (macOS)
  IsisUITests/             XCUITest flows (macOS)
docs/                      Architecture, verification, limits
```

## Documentation

- [Architecture](docs/architecture.md): data model, storage keys, scheduling,
  timer arithmetic, label reader, and RTL handling.
- [Verification](docs/verification.md): what was built and tested, on which
  host, and what was not.
- [Limits](docs/limits.md): clinical scope, notification reliability, backup,
  and platform gaps.
- [Arabic editions](docs/ar/architecture.md): the same documents in Arabic,
  starting with the architecture page.

<p align="center"><picture><source media="(prefers-color-scheme: light)" srcset="assets/brand/lockup-horizontal-light.svg"><img src="assets/brand/lockup-horizontal-dark.svg" alt="Sifr" width="240"></picture><br><sub><a href="https://sifr.is-a.dev/p/isis/">Isis</a> · part of <a href="https://sifr.is-a.dev">Sifr</a> · <a href="assets/brand/README.md">Brand assets</a></sub></p>

## License

MIT. See [LICENSE](LICENSE).

Author: Mohamed Salahy
`<salahy@tutanota.com>`
