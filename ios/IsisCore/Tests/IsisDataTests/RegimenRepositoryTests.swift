import XCTest
@testable import IsisData
@testable import IsisDomain

/// Behaviour-contract tests for the repository. Every assertion here has a
/// counterpart in the Android `RegimenRepositoryTest`, so a divergence between
/// the two platforms shows up as a failing test rather than a silent drift.
final class RegimenRepositoryTests: XCTestCase {
    private var store: InMemoryKeyValueStore!
    private var repository: RegimenRepository!
    private let today = LocalDate(year: 2026, month: 11, day: 30)!

    override func setUp() {
        super.setUp()
        store = InMemoryKeyValueStore()
        repository = RegimenRepository(store: store, today: { self.today })
    }

    // MARK: - Seeding

    func testSeedingStoresStartDateAndTheDefaultCatalog() {
        XCTAssertEqual(repository.getStartDate(), today)
        XCTAssertEqual(repository.getMedications().map(\.id), DefaultRegimenCatalog.defaultMedications().map(\.id))
    }

    func testSeedingIsIdempotent() {
        let before = store.getString("medications_json", defaultValue: nil)
        _ = RegimenRepository(store: store, today: { self.today })
        XCTAssertEqual(store.getString("medications_json", defaultValue: nil), before)
    }

    func testUnseededRepositoryStartsEmpty() {
        let empty = RegimenRepository(store: InMemoryKeyValueStore(), seedDefaults: false)
        XCTAssertTrue(empty.getMedications().isEmpty)
    }

    // MARK: - Protocol day

    func testProtocolDayIsOneBased() {
        XCTAssertEqual(repository.getCurrentProtocolDay(), 1)
        repository.setStartDate(today.adding(days: -9))
        XCTAssertEqual(repository.getCurrentProtocolDay(), 10)
    }

    func testFutureStartDateStillReportsDayOne() {
        repository.setStartDate(today.adding(days: 5))
        XCTAssertEqual(repository.getCurrentProtocolDay(), 1)
    }

    func testCorruptStartDateFallsBackToToday() {
        store.putString("start_date", "not-a-date")
        XCTAssertEqual(repository.getStartDate(), today)
    }

    // MARK: - Checklist

    func testChecklistIsGroupedBySlotThenMedication() {
        let checklist = repository.getDailyChecklist()
        let slots = checklist.map(\.slot)

        // Slots must appear in MORNING, MIDDAY, EVENING, NIGHT order.
        XCTAssertEqual(slots, slots.sorted { lhs, rhs in
            DaySlot.allCases.firstIndex(of: lhs)! < DaySlot.allCases.firstIndex(of: rhs)!
        })
        XCTAssertEqual(Set(checklist.map(\.entryKey)).count, checklist.count)
        XCTAssertTrue(checklist.allSatisfy { $0.currentDay == 1 && !$0.isCourseExpired })
    }

    func testFusiZonCourseExpiresAfterSevenDays() {
        repository.setStartDate(today.adding(days: -7))
        let entry = repository.getDailyChecklist()
            .first { $0.medication.id == "fusizon_cream" }
        XCTAssertNotNil(entry)
        XCTAssertEqual(entry?.currentDay, 8)
        XCTAssertEqual(entry?.isCourseExpired, true)
    }

    func testTogglingAnEntryFlipsAndPersistsIt() {
        let key = repository.entryKey(medicationID: "performa_spray", slot: .morning)
        XCTAssertTrue(repository.toggleEntryCompletion(key))
        XCTAssertEqual(repository.getCompletedEntryKeys(), [key])
        XCTAssertFalse(repository.toggleEntryCompletion(key))
        XCTAssertTrue(repository.getCompletedEntryKeys().isEmpty)
    }

    func testCompletionIsScopedToTheDay() {
        let key = repository.entryKey(medicationID: "performa_spray", slot: .morning)
        repository.markEntryCompleted(key)
        XCTAssertEqual(repository.getCompletedEntryKeys(onDate: today.adding(days: 1)), [])
    }

    func testMarkingASlotCompletesOnlyActiveDoses() {
        repository.setStartDate(today.adding(days: -7))
        let completed = repository.markSlotCompleted(.morning)
        XCTAssertTrue(completed.contains(repository.entryKey(medicationID: "performa_spray", slot: .morning)))
        // Fusi-Zon is a 7-day course and is expired on day 8.
        XCTAssertFalse(completed.contains(repository.entryKey(medicationID: "fusizon_cream", slot: .morning)))
    }

    func testMarkingAnEmptySlotIsANoOp() {
        repository.saveMedications([])
        XCTAssertTrue(repository.markSlotCompleted(.morning).isEmpty)
    }

    func testClearingTodayRemovesTheDayFromHistory() {
        repository.markEntryCompleted(repository.entryKey(medicationID: "performa_spray", slot: .morning))
        XCTAssertFalse(store.getStringSet("done_dates", defaultValue: []).isEmpty)
        repository.clearTodayChecklist()
        XCTAssertTrue(repository.getCompletedEntryKeys().isEmpty)
        XCTAssertTrue(store.getStringSet("done_dates", defaultValue: []).isEmpty)
    }

    func testCompletionHistoryIsPrunedAfterThirtyDays() {
        let old = today.adding(days: -40).isoString
        store.putStringSet("done_dates", [old, today.isoString])
        store.putStringSet("done_\(old)", ["performa_spray_morning"])

        repository.pruneCompletionHistory()

        XCTAssertEqual(store.getStringSet("done_dates", defaultValue: []), [today.isoString])
        XCTAssertFalse(store.contains("done_\(old)"))
    }

    func testCorruptCompletionMarkersAreDropped() {
        store.putStringSet("done_dates", ["garbage", today.isoString])
        repository.pruneCompletionHistory()
        XCTAssertEqual(store.getStringSet("done_dates", defaultValue: []), [today.isoString])
    }

    // MARK: - Medication editing

    func testAddingTheSameDrugUpdatesInPlaceInsteadOfDuplicating() {
        var copy = DefaultRegimenCatalog.defaultMedications()[0]
        copy.doseLabelEn = "2x Morning"
        repository.addOrUpdateMedication(copy)

        let performa = repository.getMedications().filter { $0.id == "performa_spray" }
        XCTAssertEqual(performa.count, 1)
        XCTAssertEqual(performa.first?.doseLabelEn, "2x Morning")
    }

    func testAddingADifferentDrugAppendsIt() {
        let before = repository.getMedications().count
        repository.addOrUpdateMedication(userItem(id: "user_abc", name: "Vitamin C"))
        XCTAssertEqual(repository.getMedications().count, before + 1)
        XCTAssertEqual(repository.getMedications().last?.id, "user_abc")
    }

    func testRemoveMedicationDeletesOnlyTheTarget() {
        repository.removeMedication("gapzy_lotion")
        XCTAssertFalse(repository.getMedications().contains { $0.id == "gapzy_lotion" })
        XCTAssertEqual(repository.getMedications().count, DefaultRegimenCatalog.defaultMedications().count - 1)
    }

    func testOneCorruptRowDoesNotDiscardTheRegimen() {
        store.putString("medications_json", """
        [{"id":"good","nameEn":"Good","nameAr":"","genericName":"","targetZone":"oral",\
        "slots":["morning"],"doseLabelEn":"","doseLabelAr":"","instructionsEn":"",\
        "instructionsAr":"","monograph":{"sourceAuthority":"X"}},42,{"id":""}]
        """)
        XCTAssertEqual(repository.getMedications().map(\.id), ["good"])
    }

    func testMedicationJSONRoundTripsLosslessly() throws {
        let item = DefaultRegimenCatalog.defaultMedications().first {
            $0.id == "fusizon_cream"
        }!
        repository.saveMedications([item])
        let restored = try XCTUnwrap(repository.getMedications().first)
        XCTAssertEqual(restored, item)
        XCTAssertEqual(restored.maxDays, 7)
    }

    // MARK: - Reminders

    func testReminderDefaultsFollowTheSlotDefaults() {
        let reminders = repository.getAllReminders()
        XCTAssertEqual(reminders.map(\.slot), DaySlot.allCases)
        XCTAssertEqual(repository.getReminderConfig(.morning).timeLabel, "08:30")
        XCTAssertEqual(repository.getReminderConfig(.midday).timeLabel, "14:00")
        XCTAssertEqual(repository.getReminderConfig(.evening).timeLabel, "20:30")
        XCTAssertEqual(repository.getReminderConfig(.night).timeLabel, "22:00")
        XCTAssertTrue(reminders.allSatisfy(\.enabled))
    }

    func testReminderTimesAreClampedOnSave() {
        repository.saveReminderConfig(ReminderConfig(slot: .morning, hour: 31, minute: 99, enabled: false))
        let saved = repository.getReminderConfig(.morning)
        XCTAssertEqual(saved.hour, 23)
        XCTAssertEqual(saved.minute, 59)
        XCTAssertFalse(saved.enabled)
    }

    // MARK: - Preferences

    func testPreferenceDefaultsAndPersistence() {
        XCTAssertEqual(repository.getLanguage(), .en)
        XCTAssertEqual(repository.getThemePreference(), .system)
        XCTAssertTrue(repository.isVibrationEnabled())
        XCTAssertFalse(repository.hasAcceptedDisclaimer())

        repository.setLanguage(.ar)
        repository.setThemePreference(.dark)
        repository.setVibrationEnabled(false)
        repository.setDisclaimerAccepted(true)

        XCTAssertEqual(repository.getLanguage(), .ar)
        XCTAssertEqual(repository.getThemePreference(), .dark)
        XCTAssertFalse(repository.isVibrationEnabled())
        XCTAssertTrue(repository.hasAcceptedDisclaimer())
    }

    // MARK: - Active timer

    func testActiveTimerRoundTripsAndClears() throws {
        let timer = ActiveTimerState(
            id: "performa_spray",
            labelEn: "Performa → Gapzy Dry Window",
            labelAr: "انتظار جفاف بيرفورما قبل جابزي",
            totalSeconds: 2_700,
            remainingSeconds: 1_800,
            endEpochMillis: 1_800_000_000_000,
            isRunning: true,
            isCompleted: false
        )
        repository.saveActiveTimer(timer)
        XCTAssertEqual(try XCTUnwrap(repository.getActiveTimer()), timer)

        repository.saveActiveTimer(nil)
        XCTAssertNil(repository.getActiveTimer())
    }

    func testCorruptTimerJSONIsIgnored() {
        store.putString("active_timer_json", "{not json")
        XCTAssertNil(repository.getActiveTimer())
    }

    // MARK: - File store

    func testFileStorePersistsAcrossInstancesAndKeepsSetsIndependent() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("isis-store-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("prefs.json")

        let first = FileKeyValueStore(fileURL: url)
        first.putStringSet("done_dates", ["2025-01-06", "2025-01-06"])
        first.putInt("rem_hour_morning", 7)

        let second = FileKeyValueStore(fileURL: url)
        XCTAssertEqual(second.getStringSet("done_dates", defaultValue: []), ["2025-01-06", "2025-01-06"])
        XCTAssertEqual(second.getInt("rem_hour_morning", defaultValue: 0), 7)

        var local = second.getStringSet("done_dates", defaultValue: [])
        local.insert("2025-01-27")
        XCTAssertEqual(second.getStringSet("done_dates", defaultValue: []).count, 2,
                       "string sets must be copied on read, like SharedPreferences")
    }

    // MARK: - Helpers

    private func userItem(id: String, name: String) -> MedicationItem {
        MedicationItem(
            id: id,
            nameEn: name,
            nameAr: "",
            genericName: name,
            doseLabelEn: "1 tablet daily",
            doseLabelAr: "",
            targetZone: .oral,
            slots: [.morning],
            instructionsEn: "",
            instructionsAr: "",
            monograph: DrugMonograph(sourceAuthority: "User Custom Entry"),
            isUserAdded: true
        )
    }
}

