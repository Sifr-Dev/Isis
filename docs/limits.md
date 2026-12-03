# Limits

**English** | [العربية](ar/limits.md)

Isis is a reminder and record-keeping tool for a regimen that already exists. It
is not a prescribing system, an interaction checker, or a medical device. This
page lists the boundaries that matter in use, so nothing here is discovered
later.

## Clinical scope

- **No drug interaction checking.** The app stores and displays drug-label text,
  including the `drug_interactions` section when the source label has one. It
  does not compare two medications, flag a pair, or rank severity.
- **No dosing advice.** A dose is whatever the user typed or whatever came from
  the label. The app does not calculate a dose, split a tablet for the user,
  adjust for weight, age, kidney function, liver function, or pregnancy, or
  suggest a starting or maximum dose.
- **No contraindication or diagnosis logic.** Warnings and contraindications are
  displayed as regulatory text. The app does not decide whether they apply to
  the person using it.
- **No emergency function.** There is no call button, symptom checker, or
  escalation path. The first-run notice says to contact local emergency services.
- **Not a medical device.** The app has no regulatory clearance or certification
  and makes no claim of clinical accuracy or safety.

## Reminders and timers

- **Best-effort delivery.** A reminder can be late or missing. On Android, Doze,
  app standby, exact-alarm permission denial, battery optimization, and vendor
  task killers all affect delivery. On iOS, Focus, Notification Summary, Low
  Power Mode, and a disabled notification permission do. Neither platform
  guarantees a notification at a specific second.
- **No missed-dose alarms.** If the phone is off, in airplane mode, or has no
  notification permission, the app cannot alert. There is no escalating alarm,
  no persistent siren, and no SMS or phone call fallback.
- **One reminder per slot.** Each of the four slots has a single daily time. The
  app does not support several reminders for one medication, alternate-day
  schedules, tapers, or as-needed doses.
- **Countdowns do not survive platform termination indefinitely.** Android
  restores the deadline after process death and uses a foreground service plus a
  backup alarm, but the system can still stop the service. iOS stops the in-app
  ticker when backgrounded and relies on a scheduled notification for the end.
  The stored deadline stays correct, so reopening the app shows the right
  remaining time.
- **No lock-screen seconds on iOS.** The lock screen shows the completion
  notification at the deadline, not a live countdown.

## Data and backup

- **No cloud backup or sync.** Android sets `allowBackup="false"` and excludes
  every storage domain from backup and device transfer. iOS marks its data file
  as excluded from backup. The data does not follow the user to a new phone.
- **No export or import.** There is no file export, CSV, JSON, or share sheet.
  Moving a regimen means entering it again.
- **No account.** There is no sign-in, profile, or server-side copy that could
  restore the data.
- **Uninstall deletes the data.** Clearing app storage or uninstalling removes
  the regimen, completion history, and timer state.
- **Completion history is bounded.** Entries older than 30 days are pruned. The
  app is not a long-term adherence log.

## Drug-label reader

- **Network required for new searches.** The bundled catalog answers a few
  common entries offline. Everything else needs a working connection and a
  reachable `api.fda.gov` or `rxnav.nlm.nih.gov`.
- **Public endpoints change.** The reader depends on the current OpenFDA and
  RxNorm response shapes. A schema change, rate limit, outage, or regional block
  produces an error or no results; the app does not retry or fall back to a
  bundled copy of the full label.
- **English label text only.** The reader does not translate the FDA sections
  into Arabic. The Arabic overview for an unmapped drug is a short generated
  description, not a translated label.
- **No package scanning.** There is no camera, OCR, or barcode input. The user
  types a name.
- **Partial labels.** Some products publish only part of a structured label. A
  missing section stays missing. The app does not reconstruct it.
- **No interaction, dose, or pediatric parsing.** The sections are displayed as
  prose. The reader does not turn them into structured rules.
- **RxNorm entries are references, not labels.** When OpenFDA has no match, the
  RxNorm fallback returns a standardized concept with a short reference entry,
  not a full prescribing label.
- **Arabic brand mapping is finite.** The built-in map covers common regional
  brand names. An unlisted Arabic brand is transliterated, which may produce no
  match or an approximate one.

## Platform coverage

- **Android device behaviour is unverified.** The project builds and its JVM
  tests pass, but notification delivery, exact-alarm permission flows, the
  foreground service under battery optimization, reboot re-arming, and RTL
  rendering have not been exercised on a physical device or emulator in this
  environment.
- **The iOS app target is unverified here.** The portable core compiles and its
  tests run on Linux. The Xcode target, app unit tests, render tests, and UI
  tests require macOS and have not been run on this machine. Notification
  delivery, VoiceOver, and haptics require a device or simulator.
- **No accessibility audit on device.** Accessibility labels exist for the
  controls that need them, and type scales with Dynamic Type on iOS and `sp` on
  Android. Screen reader speech and focus order have not been verified on either
  platform.
- **No release signing in the repository.** A release APK is unsigned unless a
  local `keystore.properties` is supplied. The iOS app has no signing team or
  provisioning profile configured.

## Security and privacy boundaries

- **The device is the trust boundary.** Anyone with the unlocked phone can read
  the regimen. There is no app lock, biometric gate, or encrypted database
  beyond the platform's own file protection.
- **Search terms are not private from the network.** A drug search sends the
  typed term to a public U.S. government API. The app sends nothing else, but the
  term itself leaves the device.
- **No telemetry.** There is no crash reporting, analytics SDK, advertising ID,
  or remote configuration. A failure leaves no trace outside the device unless
  the user reports it.
