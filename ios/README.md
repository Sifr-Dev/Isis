# Isis for iOS

A native SwiftUI port of the Android Isis app: the same bilingual regimen
checklist, drug-label reader, absorption/drying countdowns, daily reminders and
first-run medical notice, reimplemented with Apple frameworks instead of
Compose.

The Android source in `app/` is the behaviour contract. Where the platforms
differ, the difference is listed in [Platform mapping](#platform-mapping) and
[Device-only limits](#device-only-limits) rather than papered over.

> **Not medical advice.** Isis is not a medical device and does not diagnose,
> prescribe, or provide emergency care. Always follow your clinician and the
> official product label.

## Layout

```
ios/
├── Isis.xcodeproj/            Conventional Xcode project (shared "Isis" scheme)
├── IsisApp/                   App target: SwiftUI screens + platform adapters
│   ├── IsisApp.swift          @main entry point and composition root
│   ├── AppEnvironment.swift   Composition root and the injectable seams
│   ├── AppModel.swift         Observable state and every screen action
│   ├── Localization.swift     Typed English/Arabic copy (in-app language)
│   ├── Support/               Notifications, countdown engine, haptics
│   └── Views/                 Root shell, 4 tabs, 2 sheets, design components
├── IsisTests/                 Unit, model and render/snapshot tests
├── IsisUITests/               XCUITest end-to-end flows
├── IsisCore/                  Portable Swift package (Linux-testable)
│   ├── IsisDomain             Models, catalog, timer/reminder math, drug search
│   ├── IsisData               Repository + persistence seam
│   └── NegativeTheme          Isolated design-token module (no SwiftUI import)
└── scripts/                   Linux toolchain helper (portable tests only)
```

`IsisCore` is platform-neutral on purpose: the domain, repository, reminder and
timer rules are the same code the app runs, and they are exercised by
`swift test` on Linux as well as on macOS. `NegativeTheme` is deliberately a
separate module with no SwiftUI dependency, so palette/contrast rules are
unit-testable and reusable.

## Requirements

| Component | Version |
| --- | --- |
| Xcode | 16 or newer (iOS 17 SDK) |
| Deployment target | iOS 17.0 |
| Swift | 5 language mode (Swift 6 toolchain) |
| Swift package tools | 6.0 |

No third-party dependencies.

## Build and test

Hosted macOS (what CI runs, no signing secrets):

```bash
xcodebuild \
  -project Isis.xcodeproj -scheme Isis -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  test
```

Portable core only, on any supported Swift platform:

```bash
cd IsisCore && swift test
```

On Linux, `scripts/install-swift-linux.sh` installs a project-local toolchain and
adds SONAME shims for `libncurses`/`libxml2` on the toolchain's own RUNPATH
(SwiftPM sanitises `LD_LIBRARY_PATH` for compiler jobs). Run package commands via
`scripts/swift` so the right toolchain is used.

The Xcode app target cannot be built on Linux: SwiftUI, UserNotifications and
UIKit are Apple-only. Everything that can be verified off-device is in
`IsisCore`.

## Parity with the Android app

| Android behaviour | iOS implementation | Status |
| --- | --- | --- |
| `RegimenRepository` keys, seeding, completion history, 30-day pruning, corrupt-row tolerance | `IsisData.RegimenRepository` over the same key/value contract | Same behaviour, tests ported |
| Default six-medication catalog | `IsisDomain.DefaultRegimenCatalog` | Verbatim copy incl. Arabic monographs |
| Daily checklist grouped by slot with course expiry | `AppModel.checklist` / `TodayView` | Same ordering and expiry rule |
| First-run medical/privacy notice, re-openable in Settings | `DisclaimerView`, `SettingsView` | Same copy, same gating |
| Language toggle (EN/AR) + full RTL | `AppModel.language`, `layoutDirection` environment | Same runtime switch, mirrored layout |
| Theme cycle system → light → dark | `NegativeTheme.ThemeMode.next` | Same cycle, same tokens |
| Slot reminders via `AlarmManager`, re-armed on boot/timezone change | `UNCalendarNotificationTrigger` repeating triggers | Platform owns re-arming; see mapping table |
| "Mark Slot Done" notification action | `UNNotificationAction` + delegate | Same effect: completes active doses in that slot |
| Ongoing countdown notification with pause/+1m/stop | Timer banner + completion notification | Different: see device-only limits |
| Wall-clock deadline, resume after process death | `TimerEngine.syncFromStorage()` from `endEpochMillis` | Same arithmetic, same rounding-up |
| Completion vibration | `UINotificationFeedbackGenerator` | Equivalent haptic; no custom waveform |
| Notification channels (reminders/ongoing/alerts) | Categories + `interruptionLevel: .timeSensitive`, separate identifiers | Same user-facing split, iOS semantics |
| OpenFDA + RxNorm search, Arabic→English mapping, local fallback | `IsisDomain.DrugSearch` + `LiveDrugSearch` (`URLSession`) | Same URLs, same merge/fallback order |
| Journal sheet with in-monograph filter and own language toggle | `JournalSheet` | Same sections and order |
| Add-medication sheet with validation and fallbacks | `AddMedicationSheet` | Same fallbacks (dose, names, instructions) |
| 15/30/45m quick timers, three presets, 5–90m slider | `TodayView`, `TimersView` | Same ranges (slider step 5) |
| Accessibility labels (`cd_*` strings) | `AppStrings.cd*`, applied to every control | Same labels, VoiceOver-tested |
| System font scaling (`sp`) | `NegativeTypeScaling` + `.negativeFont` reads `dynamicTypeSize` | Equivalent; every screen is rendered at accessibility sizes in tests |
| Localized app name (Isis / إيزيس) | `en.lproj` + `ar.lproj` `InfoPlist.strings`, `CFBundleLocalizations` | Same names; system permission prompts localize too |
| Data excluded from platform backup | `FileKeyValueStore` sets `isExcludedFromBackup` | Same promise on iOS |
| No accounts, analytics or telemetry | No such code or SDK; ephemeral URLSession, no cache | Same |

### Platform mapping

| Concern | Android | iOS |
| --- | --- | --- |
| Persistent store | `SharedPreferences` (private) | Atomic JSON file in Application Support, backup-excluded |
| Daily reminder | `AlarmManager` + broadcast receiver | `UNCalendarNotificationTrigger` (repeats daily) |
| Exact timing control | `SCHEDULE_EXACT_ALARM` permission | No equivalent; delivery is best-effort near the time |
| Countdown while backgrounded | Foreground service (`specialUse`) | Persisted deadline + one-shot `UNTimeIntervalNotificationTrigger` + foreground resync |
| Reboot/timezone re-arm | `BootReceiver` | Platform keeps calendar triggers; no app-side receiver needed |
| Timer completion signal | Alarm + notification + vibration | Local notification + success haptic |
| Vibration pattern | `VibrationEffect` waveform | `UINotificationFeedbackGenerator` |
| Threading | Coroutines | `@MainActor` model/engine + `Task` ticker |
| Strings | `strings.xml` + `values-ar` | Typed `AppStrings` provider (both languages in one reviewable file) |

### Device-only limits

These cannot be verified by CI and are the device-only gaps versus Android:

- **No live lock-screen countdown.** iOS forbids indefinite foreground services
  for a timer, so the ongoing tick is in-app only. The countdown is correct
  whenever the app is foreground (recomputed from the stored deadline), and the
  completion alert is scheduled for the deadline, but the lock screen shows a
  static "timer complete" notification at the end rather than ticking seconds.
- **Delivery is not "exact alarm" exact.** iOS may defer a notification while
  Focus/Notification Summary or Low Power Mode are active. Android can request
  exact-alarm access; iOS has no equivalent knob.
- **Repeating reminder copy is fixed when scheduled.** Notification bodies list
  the doses that were pending when the reminder was last armed. The app re-arms
  them on every state change, language change and foreground transition; a
  Notification Service Extension would be needed to recompute at delivery time.
- **Haptics.** The Android waveform pattern is replaced by the standard success
  notification haptic. The Settings toggle still gates it.
- **Foreground completion.** The completion notification is armed for the
  deadline and fires when the app is backgrounded or terminated. If the timer
  finishes while Isis is visible, the pending alert is cancelled and the banner
  plus haptic signal completion instead of posting a duplicate notification.
- **Permission timing.** Android asks for notification permission at launch; iOS
  asks after the first-run notice is accepted, so the prompt is contextual. A
  denied state surfaces a hint and a deep link to iOS Settings.
- **Background audio/vibration.** Neither platform is used; no background modes
  are declared, so App Review sees a timer that only runs while visible plus
  scheduled notifications.

## Evidence levels

| Level | What it proves | Where |
| --- | --- | --- |
| Linux, verified locally | Domain, repository, reminder/timer math, drug-search parsing, palette contrast and copy parity compile and pass (`swift test`, 88 tests) | `IsisCore/Tests` |
| Hosted macOS CI | The Xcode project builds, the app links the local package, 38 unit/render/snapshot tests and 8 XCUITest flows pass on an iOS simulator, unsigned | `.github/workflows/ios.yml` |
| Device-only | Notification delivery timing, lock-screen presentation, real haptics, VoiceOver speech | Manual |

## Privacy

Same model as Android: the regimen, reminders, completion history and timer
state live in one backup-excluded file inside the app container. There is no
account, analytics, advertising or telemetry. Network access happens only on an
explicit drug search, which sends the query term to `api.fda.gov` and
`rxnav.nlm.nih.gov`; responses are not cached and no app data is attached.

## License

MIT — see the repository [LICENSE](../LICENSE). Author: Mohamed Salahy
`<264395179+mohamedsalahi@users.noreply.github.com>`.
