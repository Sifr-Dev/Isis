# Architecture

**English** | [العربية](ar/architecture.md)

Isis has two native front ends over the same behavioural contract. Android is
Kotlin with Jetpack Compose. iOS is SwiftUI over a portable Swift package. The
domain rules, storage keys, and timer arithmetic are duplicated by design so each
platform uses its own idioms rather than a shared runtime, and the two
implementations are verified against the same tests.

## Modules

```text
Android                                  iOS
app/src/main/java/com/isis/regimen/      ios/
  data/     storage seam + repository      IsisCore/Sources/IsisData/
  model/    domain models + catalog        IsisCore/Sources/IsisDomain/
  network/  OpenFDA and RxNorm             IsisCore/Sources/IsisDomain/DrugSearch.swift
  notifications/ channels + alarms         IsisApp/Support/NotificationScheduler.swift
  timer/    foreground service + math      IsisApp/Support/TimerEngine.swift
  ui/       Compose screens + theme        IsisApp/Views/ + IsisCore/Sources/IsisTheme/
```

The Android repository sits behind a small `KeyValueStore` interface with a
`SharedPreferences` implementation and an in-memory test double. The iOS
repository sits behind the same idea with `FileKeyValueStore` and
`InMemoryKeyValueStore`. In both cases the repository is the only writer of
regimen state, and the platform layer is a thin adapter.

## Data model

The domain types are equivalent on both platforms.

| Type | Fields | Purpose |
| --- | --- | --- |
| `MedicationItem` | id, English and Arabic name, generic name, dose labels, target zone, slots, instructions, safety note, course length, wait timer, monograph | One regimen entry |
| `DaySlot` | morning, midday, evening, night, each with a default time | Checklist grouping and reminder key |
| `TargetZone` | scalp, hair strands, face, oral, affected skin, other | Where the product is applied |
| `DrugMonograph` | authority, SPL set id, effective date, brand, generic, manufacturer, route, class, Arabic overview, eight label sections | A label snapshot attached to a medication |
| `ChecklistEntry` | entry key, medication, slot, completion, current day, expired flag | One row on the daily screen |
| `ActiveTimerState` | id, labels, total seconds, remaining seconds, wall-clock deadline, running and completed flags | The live countdown |
| `ReminderConfig` | slot, hour, minute, enabled | One daily reminder |

`MedicationItem` serializes to JSON with every field, including the nested
monograph. The list is stored as a single JSON array string. Both repositories
decode leniently: a row that fails to parse or has an empty id is skipped, and
the rest of the regimen survives.

### Storage layout

Android uses the private preferences file `isis_regimen_prefs_v2`. iOS uses the
same preference name for its single JSON document in Application Support.

| Key | Value |
| --- | --- |
| `language` | `en` or `ar` |
| `theme` | `system`, `light`, or `dark` |
| `start_date` | Protocol start date, ISO `yyyy-MM-dd` |
| `medications_json` | JSON array of medication records |
| `vibration_enabled` | Boolean |
| `active_timer_json` | Serialized `ActiveTimerState`, absent when idle |
| `disclaimer_accepted_v1` | Boolean |
| `done_dates` | Set of dates that have completion data |
| `done_<yyyy-MM-dd>` | Set of `<medicationId>_<slot>` keys completed that day |
| `rem_hour_<slot>`, `rem_min_<slot>`, `rem_enabled_<slot>` | Reminder configuration per slot |

On first launch the repository writes the start date as today and seeds six
sample entries from `DefaultRegimenCatalog`. The catalog is a worked example of
a clinician-agreed hair and skin plan, not a formulary.

Protocol day is 1-based and clamps at 1 for a start date in the future. A
medication with `maxDays` is marked expired when the protocol day is greater than
that limit. Expired rows stay visible, cannot be toggled, and are skipped by the
notification action that completes a slot.

Completion history is pruned on every write: dates older than 30 days are
removed, including corrupt date markers that cannot be parsed. This bounds
storage without deleting the current day.

## Reminder scheduling

### Android

Each slot owns one one-shot `AlarmManager` alarm. The next trigger is computed
with `java.time` in the device zone: take today's date at the configured local
time, and if that instant is not after now, use tomorrow. A time that does not
exist on a spring-forward day is resolved by `ZonedDateTime` to the first valid
instant, so a 02:30 reminder becomes 03:30 rather than firing at a fixed offset
or disappearing.

If exact-alarm access is available, the alarm uses
`setExactAndAllowWhileIdle`. Otherwise it uses `setAndAllowWhileIdle`, which Doze
can defer. A `SecurityException` falls back to a plain `set`. The receiver posts
the notification, respects the current enabled flag in case a stale alarm was in
flight, and re-arms the next day because alarms are one-shot.

`BootReceiver` re-arms every enabled slot after `BOOT_COMPLETED`, a time change,
a timezone change, and an app update. The application class also re-arms on
startup, so a force-stop cannot leave the schedule permanently empty.

Notification channels are split by purpose: high-importance dose reminders,
low-importance silent countdown, and high-importance timer completion. The
vibration preference is written back to the reminder and completion channels
because Android fixes channel vibration at creation time.

The notification carries a "Mark Slot Done" action. `ActionReceiver` completes
every active dose in that slot for today and cancels the notification.

### iOS

Each slot owns a repeating `UNCalendarNotificationTrigger` matched on hour and
minute. iOS owns the daily repetition, daylight saving, and timezone changes, so
the app has no boot receiver and no re-arm timer. Notifications use the
`.timeSensitive` interruption level and a category with the same "Mark Slot
Done" action. `NotificationRouter` receives the action and completes the slot in
the live model.

The platform difference is control. iOS has no exact-alarm permission and no
way to guarantee delivery at a specific second: Focus, Notification Summary, and
Low Power Mode can defer a notification. The reminder body is built when the
notification is scheduled, so the drug names it lists reflect the regimen at
that moment; the app re-arms the reminders whenever regimen state, language, or
foreground state changes.

### Comparison

| Concern | Android | iOS |
| --- | --- | --- |
| Daily trigger | One-shot `AlarmManager`, re-armed by receiver | Repeating calendar trigger |
| Exact timing | Exact-alarm permission, inexact fallback | Best effort, no permission |
| Re-arm after reboot | `BootReceiver` | Not needed |
| Re-arm after timezone change | `BootReceiver` | Platform handles it |
| Reminder body | Built at delivery time | Built at scheduling time |
| Slot completion action | Broadcast receiver | Notification category and delegate |

## Timer arithmetic

Both platforms share the same rules:

- A duration is clamped to between 10 seconds and 24 hours.
- A running timer stores `endEpochMillis`. The displayed remainder is computed
  from that deadline, rounded up so the last sub-second still reads as one
  second.
- Pausing stores the remaining seconds and clears the deadline. Resuming sets a
  new deadline from now plus the remainder.
- Adding a minute moves the deadline forward from the later of the current
  deadline and now, so pausing then extending cannot shorten a timer.
- The countdown format is `MM:SS`, or `H:MM:SS` past an hour, using Latin digits
  and a colon in both languages.

### Android

`AbsorptionTimerService` is a `specialUse` foreground service. It renders the
deadline on a 400 ms ticker, keeps an ongoing low-importance notification with
pause, resume, +1 minute, and stop actions, and writes every state change to the
repository. A backup `AlarmManager` alarm targets the deadline so a frozen
process still wakes close to the end. Completion posts a high-importance alert
and vibrates when the preference is enabled.

The service is restarted from the persisted deadline on app launch, so killing
the process does not silently drop the timer. Battery optimization can still
stop the service; the deadline remains correct, and reopening the app restores
the right state.

### iOS

`TimerEngine` keeps the same persisted deadline. While the app is active, a
400 ms `Task` ticker renders it. When the app backgrounds, the ticker stops and a
one-shot `UNTimeIntervalNotificationTrigger` is armed for the remaining time. On
return to the foreground the remainder is recomputed from the deadline. If the
timer finishes while the app is visible, the pending notification is cancelled
and a success haptic marks completion instead of posting a duplicate alert.

iOS cannot keep an indefinite countdown alive in the background, so the lock
screen does not tick. The completion alert still arrives at the deadline through
the local notification.

## Label reader

Both platforms run the same lookup order:

1. Match the bundled catalog by English name, generic name, or normalized
   Arabic name.
2. If the query contains Arabic, match a built-in brand map such as
   `فيناستورا` to `finasteride`. If no entry matches, transliterate the Arabic to
   Latin letters and use that as an additional term.
3. Query OpenFDA structured product labeling:
   `https://api.fda.gov/drug/label.json?search=openfda.generic_name:TERM+openfda.brand_name:TERM+openfda.substance_name:TERM&limit=6`
4. If no result exists, query RxNorm:
   `https://rxnav.nlm.nih.gov/REST/drugs.json?name=TERM`

Each request uses a 9 second connect and read timeout, sends an `Isis` user
agent, and is not retried. Android stops after eight collected results. RxNorm
is capped at five entries. The iOS URL session is ephemeral with no cache.

### What is parsed

From an OpenFDA result the reader takes the `openfda` block for brand name,
generic name, manufacturer, route, and pharmacologic class, plus `set_id` and
`effective_time`. It joins the text arrays for:

- `indications_and_usage`
- `dosage_and_administration`
- `contraindications`
- `warnings_and_cautions`, then `warnings`, then `boxed_warning`
- `adverse_reactions`
- `drug_interactions`
- `clinical_pharmacology`, then `mechanism_of_action`
- `storage_and_handling`

Whitespace is collapsed and paragraphs are separated by blank lines. Missing
sections are shown as absent, not as empty headings with invented text. From an
RxNorm result the reader takes the concept name and RxCUI and presents a short
reference entry that points back to the full label.

The Arabic overview comes from the built-in brand dictionary when one matches.
For any other generic it is a generated Arabic sentence naming the molecule and
the route. It is not a translation of the English label, and the app labels it
as an FDA or NLM record rather than as clinical advice.

### What is not parsed

- No camera, OCR, barcode, or photograph of a package.
- No parsing of an arbitrary PDF or free-text leaflet.
- No Arabic-language regulatory label ingestion.
- No translation of the English sections into Arabic.
- No extraction of structured dose tables, pediatric limits, renal or hepatic
  adjustment, or interaction severity.
- No caching of label text, so an opened monograph is lost when the process
  dies and the search must run again.

## Bilingual layout

The interface language is an app preference, not the system locale, so both
platforms can switch without restarting.

On Android, `IsisApp` wraps the whole tree in
`CompositionLocalProvider(LocalLayoutDirection provides Rtl)` when the language
is Arabic. Screens use `start` and `end` padding, `Alignment.Start`, and
directional arrangements, so the mirroring is inherited rather than coded per
screen. Icons in use are non-directional. Strings come from
`res/values/strings.xml` and `res/values-ar/strings.xml`, and in-app copy that is
part of the domain model carries separate English and Arabic fields.

On iOS, `RootView` sets `.environment(\.layoutDirection, .rightToLeft)` for
Arabic on both the first-run screen and the main shell, including the sheets. The
copy is a typed `AppStrings` provider with both languages in one file, and
display names, doses, instructions, and monographs are selected through the same
language value.

Arabic is written as Arabic. It is not a sentence-by-sentence rendering of the
English. Where a clinical term is more precise in English, the Arabic keeps the
English term in parentheses, which is how the source material is read in
practice.

## Threading and lifecycle

Android uses coroutines. The repository is synchronous over
`SharedPreferences`, the search runs on `Dispatchers.IO`, and the timer service
owns a main-dispatcher scope. iOS uses `@MainActor` on the model, engine, and
notification scheduler, with `Task` for the ticker and search. Search state is
modelled explicitly as idle, loading, results, empty, or failed so no screen has
to infer a state from a nullable field.
