# Isis — Bilingual Clinical Regimen Companion

Isis is a native Android app for keeping a personal medication and topical
regimen on schedule. It combines a daily checklist, bilingual drug-label reader,
absorption/drying countdown timers, and exact daily reminders in one offline-first
package.

<p>
  <a href="README.ar.md"><img alt="Negative" src="assets/negative-mark.svg" width="34" height="34"></a>
  <br>
  <sub><strong>Negative</strong> · portfolio mark · <a href="README.ar.md">العربية</a> · <strong>English</strong></sub>
</p>

> **Not medical advice.** Isis is not a medical device and does not diagnose,
> prescribe, or provide emergency care. Always follow your clinician and the
> official product label. Do not start, stop, or change a dose because of this
> app. For a medical emergency, contact local emergency services.

## Features

- **Daily regimen checklist** grouped by morning, midday, evening, and bedtime,
  with per-day completion state and course-length limits.
- **Bilingual UI (English / العربية)** with runtime switching and full RTL
  mirroring. Drug names, doses, instructions, safety notes, and monograph
  summaries are shown in the selected language when available.
- **Drug-label search** against public U.S. FDA OpenFDA structured product
  labeling and NIH/NLM RxNorm, with a local catalog fallback and a full
  monograph reader. Arabic brand queries map to their English generic names.
- **Absorption and drying timers** backed by a foreground service, a wall-clock
  deadline (survives process death), a lock-screen notification, pause/resume,
  and a completion alarm.
- **Daily reminders** per slot using exact alarms when the user grants access
  and a doze-friendly inexact fallback otherwise. Alarms are re-armed after
  reboot, timezone changes, and app updates.
- **Material 3 design** with light, dark, and system themes, edge-to-edge
  layout, tabular countdown numerals, and 48 dp interactive targets.
- **First-run medical and privacy notice**, empty/loading/error states, input
  validation for custom medications and reminder times.

## Privacy

Regimen data, reminder settings, completion history, and timer state are stored
only in the app's private `SharedPreferences` and are excluded from Android cloud
backup and device transfer. There is no account, analytics, advertising, or
telemetry.

The app requests `INTERNET` solely for explicit drug-label searches, which send
the search term to `api.fda.gov` and `rxnav.nlm.nih.gov`. No regimen or personal
data is included in those requests. See `app/src/main/res/xml/data_extraction_rules.xml`.

## Requirements

Verified against the current installed toolchain:

| Component | Version |
| --- | --- |
| JDK | OpenJDK 27.0.1.1 (build target Java 17) |
| Gradle | 9.6.0 (wrapper) |
| Android Gradle Plugin | 9.5.2 |
| Kotlin | 2.2.10 |
| Compose BOM | 2026.11.01 |
| Android SDK Platform | 37.2 |
| Build-Tools | 37.0.0 |
| minSdk / targetSdk | 26 / 37 |

Set `sdk.dir` in `local.properties` (not committed) or `ANDROID_HOME`.

## Build and test

```bash
./gradlew assembleDebug          # debug APK
./gradlew testDebugUnitTest      # 50 JVM tests
./gradlew lintDebug              # Android lint (0 errors, 2 warnings)
./gradlew assembleRelease        # minified release APK (unsigned by default)
```

The debug APK is written to `app/build/outputs/apk/debug/app-debug.apk`.
`build_apk.sh` / `build_apk.bat` wrap the debug build for convenience.

Release signing is optional and never committed. Create `keystore.properties` in
the repository root with `storeFile`, `storePassword`, `keyAlias`, and
`keyPassword` to sign a release locally; CI release artifacts are unsigned
unless signing secrets are configured.

## Architecture

```
app/src/main/java/com/isis/regimen/
├── data/          KeyValueStore seam + RegimenRepository (single source of truth)
├── model/         JSON-serialisable domain models + default catalog
├── network/       OpenFDA / RxNorm label search (no persistence)
├── notifications/ Channel setup, reminder scheduling, receivers
├── timer/         Foreground countdown service and pure timer math
└── ui/            Compose screens, Material 3 theme, bilingual copy
```

Pure scheduling (`ReminderSchedule`, `TimerMath`) and persistence
(`RegimenRepository` over `KeyValueStore`) are separated from Android framework
code so they are covered by JVM tests.

## Testing

`app/src/test` covers repository persistence and per-day completion, course
expiry, completion-history pruning, reminder normalisation, DST and timezone
scheduling, countdown arithmetic, notification copy, and model JSON round trips.

## CI

`.github/workflows/build-apk.yml` runs `assembleDebug`, unit tests, and lint on
every push to `main`, uploads the APK and test/lint reports. Tagged `v*` builds
run the release workflow.

## iOS app (SwiftUI)

A native SwiftUI port with the same behaviour contract lives in [`ios/`](ios/):
four tabs (Today, Timers, Drugs, Settings), the first-run medical notice, the
bilingual copy with RTL mirroring, the FDA/NLM drug journal, and wall-clock
countdowns with local notifications. It is split into an Xcode app target plus a
portable Swift package (`IsisDomain`, `IsisData`, `NegativeTheme`) that also
builds and tests on Linux.

```bash
cd ios/IsisCore && swift test        # portable core (91 tests)
cd ios && xcodebuild -project Isis.xcodeproj -scheme Isis \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO test       # app + UI tests (macOS)
```

`.github/workflows/ios.yml` builds and tests unsigned on a macOS simulator and
runs the core package on Linux. See [`ios/README.md`](ios/README.md) for the
feature-parity matrix and the platform differences (iOS has no indefinite
foreground countdown; completion alerts are scheduled instead).

## Limitations

- Drug search requires network access and depends on the availability and
  wording of public FDA/NLM endpoints; the bundled catalog is a local fallback,
  not an exhaustive drug database.
- Exact reminder timing depends on the Android exact-alarm permission. Without
  it, reminders may be delayed by Doze.
- The bundled regimen catalog is a sample of a clinician-agreed plan; it is not
  a prescribing recommendation. Users add their own medications.
- No cloud sync or multi-device support by design.
- Release artifacts are unsigned unless the optional keystore is configured.

## License

MIT — see [LICENSE](LICENSE).

Author: Mohamed Salahi `<264395179+mohamedsalahi@users.noreply.github.com>`
