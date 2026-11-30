import Foundation
import IsisDomain

/// Single source of truth for regimen state.
///
/// All storage goes through `KeyValueStore` so the repository can be exercised
/// by tests with an in-memory store. `today` is injectable for deterministic
/// date-dependent tests. Keys and semantics intentionally match the Android
/// repository so the two implementations stay a behaviour contract.
public final class RegimenRepository {
    public static let preferencesName = "isis_regimen_prefs_v2"
    public static let completionHistoryDays = 30

    private enum Key {
        static let language = "language"
        static let theme = "theme"
        static let startDate = "start_date"
        static let medications = "medications_json"
        static let vibration = "vibration_enabled"
        static let activeTimer = "active_timer_json"
        static let disclaimerAccepted = "disclaimer_accepted_v1"
        static let doneDates = "done_dates"

        static let donePrefix = "done_"
        static let reminderHourPrefix = "rem_hour_"
        static let reminderMinutePrefix = "rem_min_"
        static let reminderEnabledPrefix = "rem_enabled_"
    }

    private let store: KeyValueStore
    private let today: () -> LocalDate

    public init(
        store: KeyValueStore,
        today: @escaping () -> LocalDate = { LocalDate.today() },
        seedDefaults: Bool = true
    ) {
        self.store = store
        self.today = today
        if seedDefaults { ensureInitialized() }
    }

    public func ensureInitialized() {
        if !store.contains(Key.startDate) {
            store.putString(Key.startDate, today().isoString)
        }
        if !store.contains(Key.medications) {
            saveMedications(DefaultRegimenCatalog.defaultMedications())
        }
    }

    // MARK: - Preferences

    public func getLanguage() -> AppLanguage {
        AppLanguage.from(code: store.getString(Key.language, defaultValue: nil))
    }

    public func setLanguage(_ language: AppLanguage) {
        store.putString(Key.language, language.code)
    }

    public func getThemePreference() -> ThemePreference {
        ThemePreference.from(code: store.getString(Key.theme, defaultValue: nil))
    }

    public func setThemePreference(_ theme: ThemePreference) {
        store.putString(Key.theme, theme.code)
    }

    public func isVibrationEnabled() -> Bool {
        store.getBoolean(Key.vibration, defaultValue: true)
    }

    public func setVibrationEnabled(_ enabled: Bool) {
        store.putBoolean(Key.vibration, enabled)
    }

    public func hasAcceptedDisclaimer() -> Bool {
        store.getBoolean(Key.disclaimerAccepted, defaultValue: false)
    }

    public func setDisclaimerAccepted(_ accepted: Bool) {
        store.putBoolean(Key.disclaimerAccepted, accepted)
    }

    // MARK: - Protocol dates

    public func getStartDate() -> LocalDate {
        guard let raw = store.getString(Key.startDate, defaultValue: nil) else { return today() }
        return LocalDate(isoString: raw) ?? today()
    }

    public func setStartDate(_ date: LocalDate) {
        store.putString(Key.startDate, date.isoString)
    }

    /// Protocol day is 1-based. A start date in the future still reports day 1.
    public func getCurrentProtocolDay(onDate date: LocalDate? = nil) -> Int {
        max(getStartDate().days(until: date ?? today()) + 1, 1)
    }

    // MARK: - Medications

    public func getMedications() -> [MedicationItem] {
        guard let raw = store.getString(Key.medications, defaultValue: nil) else { return [] }
        return MedicationCodec.decodeList(raw)
    }

    public func saveMedications(_ medications: [MedicationItem]) {
        store.putString(Key.medications, MedicationCodec.encodeList(medications))
    }

    public func addOrUpdateMedication(_ item: MedicationItem) {
        var current = getMedications()
        let existingIndex = current.firstIndex { $0.id == item.id || $0.sameRegimenEntryAs(item) }
        if let index = existingIndex {
            // Adding the same drug again updates the existing dose instead of
            // creating a duplicate checklist row.
            var updated = item
            updated.id = current[index].id
            current[index] = updated
        } else {
            current.append(item)
        }
        saveMedications(current)
    }

    public func removeMedication(_ id: String) {
        saveMedications(getMedications().filter { $0.id != id })
    }

    public func resetDefaultMedications() {
        saveMedications(DefaultRegimenCatalog.defaultMedications())
    }

    // MARK: - Checklist

    public func getDailyChecklist(onDate date: LocalDate? = nil) -> [ChecklistEntry] {
        let reference = date ?? today()
        let dayNumber = getCurrentProtocolDay(onDate: reference)
        let completed = getCompletedEntryKeys(onDate: reference)
        let medications = getMedications()

        var entries: [ChecklistEntry] = []
        for slot in DaySlot.allCases {
            for medication in medications where medication.slots.contains(slot) {
                let key = entryKey(medicationID: medication.id, slot: slot)
                let expired = medication.maxDays.map { dayNumber > $0 } ?? false
                entries.append(ChecklistEntry(
                    entryKey: key,
                    medication: medication,
                    slot: slot,
                    isCompleted: completed.contains(key),
                    currentDay: dayNumber,
                    isCourseExpired: expired
                ))
            }
        }
        return entries
    }

    public func entryKey(medicationID: String, slot: DaySlot) -> String {
        "\(medicationID)_\(slot.rawValue)"
    }

    public func getCompletedEntryKeys(onDate date: LocalDate? = nil) -> Set<String> {
        store.getStringSet(doneKey(for: date ?? today()), defaultValue: [])
    }

    /// Returns the new completion state.
    @discardableResult
    public func toggleEntryCompletion(_ entryKey: String, onDate date: LocalDate? = nil) -> Bool {
        let reference = date ?? today()
        var current = getCompletedEntryKeys(onDate: reference)
        let newState: Bool
        if current.contains(entryKey) {
            current.remove(entryKey)
            newState = false
        } else {
            current.insert(entryKey)
            newState = true
        }
        writeCompleted(reference, keys: current)
        return newState
    }

    public func markEntryCompleted(_ entryKey: String, onDate date: LocalDate? = nil) {
        let reference = date ?? today()
        var current = getCompletedEntryKeys(onDate: reference)
        current.insert(entryKey)
        writeCompleted(reference, keys: current)
    }

    /// Completes every active dose for a reminder slot; returns the touched keys.
    @discardableResult
    public func markSlotCompleted(_ slot: DaySlot, onDate date: LocalDate? = nil) -> Set<String> {
        let reference = date ?? today()
        let entries = getDailyChecklist(onDate: reference)
            .filter { $0.slot == slot && !$0.isCourseExpired && !$0.isCompleted }
        guard !entries.isEmpty else { return [] }

        var current = getCompletedEntryKeys(onDate: reference)
        for entry in entries { current.insert(entry.entryKey) }
        writeCompleted(reference, keys: current)
        return Set(entries.map(\.entryKey))
    }

    public func clearTodayChecklist(onDate date: LocalDate? = nil) {
        let reference = date ?? today()
        store.remove(doneKey(for: reference))
        removeCompletionDate(reference)
    }

    private func doneKey(for date: LocalDate) -> String {
        Key.donePrefix + date.isoString
    }

    private func writeCompleted(_ date: LocalDate, keys: Set<String>) {
        store.putStringSet(doneKey(for: date), keys)
        var dates = store.getStringSet(Key.doneDates, defaultValue: [])
        let iso = date.isoString
        dates.insert(iso)
        store.putStringSet(Key.doneDates, dates)
        pruneCompletionHistory(reference: today())
    }

    private func removeCompletionDate(_ date: LocalDate) {
        var dates = store.getStringSet(Key.doneDates, defaultValue: [])
        dates.remove(date.isoString)
        store.putStringSet(Key.doneDates, dates)
    }

    /// Drops completion keys older than `completionHistoryDays` (best effort).
    public func pruneCompletionHistory(reference: LocalDate? = nil) {
        let cutoff = (reference ?? today()).adding(days: -Self.completionHistoryDays)
        let dates = store.getStringSet(Key.doneDates, defaultValue: [])
        var retained = Set<String>()
        var changed = false
        for raw in dates {
            guard let date = LocalDate(isoString: raw) else {
                // Unknown/corrupt marker: drop it rather than keep it forever.
                changed = true
                continue
            }
            if date < cutoff {
                store.remove(doneKey(for: date))
                changed = true
            } else {
                retained.insert(raw)
            }
        }
        if changed { store.putStringSet(Key.doneDates, retained) }
    }

    // MARK: - Reminders

    public func getReminderConfig(_ slot: DaySlot) -> ReminderConfig {
        let hour = min(max(
            store.getInt(Key.reminderHourPrefix + slot.rawValue, defaultValue: slot.defaultHour), 0), 23)
        let minute = min(max(
            store.getInt(Key.reminderMinutePrefix + slot.rawValue, defaultValue: slot.defaultMinute), 0), 59)
        let enabled = store.getBoolean(Key.reminderEnabledPrefix + slot.rawValue, defaultValue: true)
        return ReminderConfig(slot: slot, hour: hour, minute: minute, enabled: enabled)
    }

    public func getAllReminders() -> [ReminderConfig] {
        DaySlot.allCases.map { getReminderConfig($0) }
    }

    public func saveReminderConfig(_ config: ReminderConfig) {
        let normalized = config.normalized()
        store.putInt(Key.reminderHourPrefix + normalized.slot.rawValue, normalized.hour)
        store.putInt(Key.reminderMinutePrefix + normalized.slot.rawValue, normalized.minute)
        store.putBoolean(Key.reminderEnabledPrefix + normalized.slot.rawValue, normalized.enabled)
    }

    // MARK: - Active timer

    public func saveActiveTimer(_ timer: ActiveTimerState?) {
        guard let timer else {
            store.remove(Key.activeTimer)
            return
        }
        guard let data = try? JSONEncoder().encode(timer),
              let text = String(data: data, encoding: .utf8)
        else { return }
        store.putString(Key.activeTimer, text)
    }

    public func getActiveTimer() -> ActiveTimerState? {
        guard let raw = store.getString(Key.activeTimer, defaultValue: nil),
              let data = raw.data(using: .utf8)
        else { return nil }
        return try? JSONDecoder().decode(ActiveTimerState.self, from: data)
    }
}

/// Lenient list coding, mirroring the Android rule that one corrupt medication
/// row must not discard the rest of the regimen.
public enum MedicationCodec {
    public static func encodeList(_ medications: [MedicationItem]) -> String {
        guard let data = try? JSONEncoder().encode(medications),
              let text = String(data: data, encoding: .utf8)
        else { return "[]" }
        return text
    }

    public static func decodeList(_ text: String) -> [MedicationItem] {
        guard let data = text.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: data) as? [Any]
        else { return [] }

        var medications: [MedicationItem] = []
        for element in array {
            guard JSONSerialization.isValidJSONObject(element),
                  let row = try? JSONSerialization.data(withJSONObject: element),
                  let item = try? JSONDecoder().decode(MedicationItem.self, from: row),
                  !item.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { continue }
            medications.append(item)
        }
        return medications
    }
}
