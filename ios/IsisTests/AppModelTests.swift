import XCTest
@testable import Isis
import IsisData
import IsisDomain
import NegativeTheme

/// Records scheduling calls so the model's notification behaviour is verified
/// without touching `UNUserNotificationCenter`.
@MainActor
final class RecordingNotifications: NotificationScheduling {
    struct SlotCall: Equatable {
        var slot: DaySlot
        var enabled: Bool
        var names: [String]
    }

    var permission: NotificationPermission = .authorized
    var requestCount = 0
    var registeredLanguages: [AppLanguage] = []
    var slotCalls: [SlotCall] = []
    var cancelledSlots: [DaySlot] = []
    var timerCompletion: Int?
    var timerCancellations = 0
    var testNotifications = 0

    func currentPermission() async -> NotificationPermission { permission }

    func requestAuthorization() async -> NotificationPermission {
        requestCount += 1
        return permission
    }

    func registerCategories(copy: AppStrings) {
        registeredLanguages.append(copy.language)
    }

    func scheduleSlotReminder(_ config: ReminderConfig, copy: AppStrings, medicationNames: [String]) {
        slotCalls.append(SlotCall(slot: config.slot, enabled: config.enabled, names: medicationNames))
    }

    func cancelSlotReminder(_ slot: DaySlot) { cancelledSlots.append(slot) }

    func scheduleAllEnabledReminders(
        _ configs: [ReminderConfig],
        copy: AppStrings,
        namesBySlot: (DaySlot) -> [String]
    ) {
        for config in configs {
            slotCalls.append(SlotCall(slot: config.slot, enabled: config.enabled, names: namesBySlot(config.slot)))
        }
    }

    func showTestNotification(copy: AppStrings) async -> Bool {
        testNotifications += 1
        return permission == .authorized
    }

    func scheduleTimerCompletion(state: ActiveTimerState, copy: AppStrings, afterSeconds: Int) {
        timerCompletion = afterSeconds
    }

    func cancelTimerCompletion() { timerCancellations += 1 }
}

@MainActor
final class AppModelTests: XCTestCase {
    private var store: InMemoryKeyValueStore!
    private var notifications: RecordingNotifications!
    private var model: AppModel!

    private let fixedNow = Date(timeIntervalSince1970: 1_796_000_000)

    private func makeSUT() {
        store = InMemoryKeyValueStore()
        notifications = RecordingNotifications()
        let environment = AppEnvironment(
            repository: RegimenRepository(store: store, today: { LocalDate.from(self.fixedNow, in: .current) }),
            search: StubDrugSearch(results: []),
            notifications: notifications,
            haptics: NoopHaptics(),
            now: { self.fixedNow }
        )
        model = AppModel(environment: environment)
    }

    // MARK: - Initial state

    func testInitialStateComesFromTheRepository() {
        makeSUT()
        XCTAssertEqual(model.language, .en)
        XCTAssertEqual(model.themeMode, .system)
        XCTAssertFalse(model.disclaimerAccepted)
        XCTAssertEqual(model.tab, .today)
        XCTAssertEqual(model.checklist.count, 8, "default catalog slot rows")
        XCTAssertEqual(model.todayProgress.completed, 0)
        XCTAssertGreaterThan(model.todayProgress.total, 0)
    }

    func testAcceptingTheDisclaimerPersistsAndRequestsPermission() async {
        makeSUT()
        model.acceptDisclaimer()
        XCTAssertTrue(model.disclaimerAccepted)
        XCTAssertTrue(model.repository.hasAcceptedDisclaimer())

        // The request is fired from a detached task; yield so it can run.
        for _ in 0..<5 { await Task.yield() }
        XCTAssertEqual(notifications.requestCount, 1)
    }

    func testReopeningTheDisclaimerDoesNotRevokeAcceptance() {
        makeSUT()
        model.acceptDisclaimer()
        model.reopenDisclaimer()
        XCTAssertFalse(model.disclaimerAccepted)
        XCTAssertTrue(model.repository.hasAcceptedDisclaimer(), "acceptance stays on disk")
    }

    // MARK: - Checklist

    func testTogglingADoseUpdatesProgressAndPersists() {
        makeSUT()
        let key = model.checklist.first!.entryKey
        let before = model.todayProgress

        model.toggle(entryKey: key)

        XCTAssertEqual(model.todayProgress.completed, before.completed + 1)
        XCTAssertTrue(model.repository.getCompletedEntryKeys().contains(key))

        model.toggle(entryKey: key)
        XCTAssertEqual(model.todayProgress.completed, before.completed)
    }

    func testResetTodayClearsEveryCompletion() {
        makeSUT()
        model.checklist.prefix(3).forEach { model.toggle(entryKey: $0.entryKey) }
        XCTAssertGreaterThan(model.todayProgress.completed, 0)
        model.resetToday()
        XCTAssertEqual(model.todayProgress.completed, 0)
    }

    func testNotificationActionCompletesTheSlot() {
        makeSUT()
        model.completeSlotFromNotification(.morning)
        let morning = model.checklist.filter { $0.slot == .morning && !$0.isCourseExpired }
        XCTAssertFalse(morning.isEmpty)
        XCTAssertTrue(morning.allSatisfy(\.isCompleted))
    }

    // MARK: - Medication editing

    func testSavingAMedicationAddsItAndReturnsToToday() {
        makeSUT()
        let item = MedicationItem(
            id: "user_test",
            nameEn: "Test Drug",
            nameAr: "",
            genericName: "Test",
            doseLabelEn: "1 tablet",
            doseLabelAr: "",
            targetZone: .oral,
            slots: [.evening],
            instructionsEn: "",
            instructionsAr: "",
            monograph: DrugMonograph(),
            isUserAdded: true
        )
        model.tab = .medications
        model.saveMedication(item)

        XCTAssertEqual(model.tab, .today)
        XCTAssertTrue(model.medications.contains { $0.id == "user_test" })
        XCTAssertTrue(model.checklist.contains { $0.medication.id == "user_test" })
        XCTAssertNil(model.addDraft)
    }

    func testRemovingAMedicationClearsItFromTheChecklist() {
        makeSUT()
        model.removeMedication("gapzy_lotion")
        XCTAssertFalse(model.medications.contains { $0.id == "gapzy_lotion" })
        XCTAssertFalse(model.checklist.contains { $0.medication.id == "gapzy_lotion" })
    }

    // MARK: - Language and theme

    func testLanguageTogglePersistsAndReRegistersNotifications() {
        makeSUT()
        model.toggleLanguage()
        XCTAssertEqual(model.language, .ar)
        XCTAssertTrue(model.isRightToLeft)
        XCTAssertEqual(model.repository.getLanguage(), .ar)
        XCTAssertEqual(notifications.registeredLanguages.last, .ar)
    }

    func testThemeCyclesThroughSystemLightDark() {
        makeSUT()
        XCTAssertEqual(model.themeMode, .system)
        model.cycleTheme()
        XCTAssertEqual(model.themeMode, .light)
        model.cycleTheme()
        XCTAssertEqual(model.themeMode, .dark)
        XCTAssertEqual(model.repository.getThemePreference(), .dark)
        model.cycleTheme()
        XCTAssertEqual(model.themeMode, .system)
    }

    // MARK: - Reminders

    func testSavingAReminderPersistsAndReschedules() {
        makeSUT()
        model.saveReminder(ReminderConfig(slot: .morning, hour: 6, minute: 15, enabled: true))
        let saved = model.reminders.first { $0.slot == .morning }
        XCTAssertEqual(saved?.hour, 6)
        XCTAssertEqual(saved?.minute, 15)
        XCTAssertTrue(notifications.slotCalls.contains { $0.slot == .morning })
    }

    func testDisabledReminderIsScheduledAsDisabled() {
        makeSUT()
        model.saveReminder(ReminderConfig(slot: .night, hour: 22, minute: 0, enabled: false))
        XCTAssertEqual(notifications.slotCalls.last { $0.slot == .night }?.enabled, false)
    }

    func testReminderNamesShowOnlyActiveUncompletedDoses() {
        makeSUT()
        model.refreshSchedules()
        let morning = notifications.slotCalls.first { $0.slot == .morning }
        XCTAssertEqual(morning?.names.count, 3, "Performa, Gapzy and Fusi-Zon are all morning doses")

        let performaKey = model.checklist.first { $0.medication.id == "performa_spray" }!.entryKey
        model.toggle(entryKey: performaKey)
        XCTAssertFalse(
            notifications.slotCalls.last { $0.slot == .morning }?.names.contains(
                model.medications.first { $0.id == "performa_spray" }!.displayName(.en)
            ) ?? true
        )
    }

    func testVibrationPreferencePersists() {
        makeSUT()
        model.setVibrationEnabled(false)
        XCTAssertFalse(model.vibrationEnabled)
        XCTAssertFalse(model.repository.isVibrationEnabled())
    }

    // MARK: - Search

    func testSuccessfulSearchShowsResults() async {
        makeSUT()
        let hit = DrugSearchResult(
            id: "fda_1",
            titleEn: "Finastura (Finasteride)",
            titleAr: "فيناستورا",
            genericName: "Finasteride",
            brandNames: "Finastura",
            manufacturer: "Acme",
            route: "ORAL",
            pharmClass: "5ARI",
            suggestedZone: .oral,
            monograph: DrugMonograph()
        )
        let environment = AppEnvironment(
            repository: RegimenRepository(store: InMemoryKeyValueStore(), today: { LocalDate.from(self.fixedNow, in: .current) }),
            search: StubDrugSearch(results: [hit]),
            notifications: RecordingNotifications(),
            haptics: NoopHaptics(),
            now: { self.fixedNow }
        )
        let model = AppModel(environment: environment)
        model.searchQuery = "finasteride"
        model.submitSearch()
        await waitUntil { model.searchPhase != .loading }

        guard case .results(let results) = model.searchPhase else {
            return XCTFail("expected results, got \(model.searchPhase)")
        }
        XCTAssertEqual(results.map(\.id), ["fda_1"])
    }

    func testEmptySearchResultShowsTheEmptyState() async {
        makeSUT()
        let environment = AppEnvironment(
            repository: RegimenRepository(store: InMemoryKeyValueStore(), today: { LocalDate.from(self.fixedNow, in: .current) }),
            search: StubDrugSearch(results: []),
            notifications: RecordingNotifications(),
            haptics: NoopHaptics(),
            now: { self.fixedNow }
        )
        let model = AppModel(environment: environment)
        model.searchQuery = "unobtainium"
        model.submitSearch()
        await waitUntil { model.searchPhase != .loading }
        XCTAssertEqual(model.searchPhase, .empty("unobtainium"))
    }

    func testFailedSearchShowsTheErrorState() async {
        makeSUT()
        let environment = AppEnvironment(
            repository: RegimenRepository(store: InMemoryKeyValueStore(), today: { LocalDate.from(self.fixedNow, in: .current) }),
            search: StubDrugSearch(results: [], error: .network("offline")),
            notifications: RecordingNotifications(),
            haptics: NoopHaptics(),
            now: { self.fixedNow }
        )
        let model = AppModel(environment: environment)
        model.searchQuery = "finasteride"
        model.submitSearch()
        await waitUntil { model.searchPhase != .loading }
        XCTAssertEqual(model.searchPhase, .failed("offline"))
    }

    func testBlankSearchDoesNothing() {
        makeSUT()
        model.searchQuery = "   "
        model.submitSearch()
        XCTAssertEqual(model.searchPhase, .idle)
    }

    func testClearingSearchResetsTheFieldAndPhase() async {
        makeSUT()
        let sut = model!
        sut.searchQuery = "finasteride"
        sut.submitSearch()
        await waitUntil { sut.searchPhase != .loading }
        sut.clearSearch()
        XCTAssertEqual(sut.searchQuery, "")
        XCTAssertEqual(sut.searchPhase, .idle)
    }

    // MARK: - Journal and add-sheet routing

    func testJournalFromSearchCanAddToRegimen() {
        makeSUT()
        let hit = DrugSearchResult(
            id: "fda_1",
            titleEn: "Finastura",
            titleAr: "فيناستورا",
            genericName: "Finasteride",
            brandNames: "Finastura",
            manufacturer: "Acme",
            route: "ORAL",
            pharmClass: "5ARI",
            suggestedZone: .oral,
            monograph: DrugMonograph(sourceAuthority: "FDA")
        )
        model.openJournal(for: hit)
        XCTAssertEqual(model.journal?.canAddToRegimen, true)

        model.addFromJournal()
        XCTAssertNil(model.journal)
        XCTAssertEqual(model.addDraft?.nameEn, "Finastura")
        XCTAssertEqual(model.addDraft?.suggestedZone, .oral)
    }

    func testJournalFromSavedMedicationCannotBeReAdded() {
        makeSUT()
        let medication = model.medications.first!
        model.openJournal(for: medication)
        XCTAssertEqual(model.journal?.canAddToRegimen, false)
    }

    func testCustomAddDraftIsEmptyAndDefaultsToOral() {
        makeSUT()
        model.startAddingCustomMedication()
        XCTAssertEqual(model.addDraft?.nameEn, "")
        XCTAssertEqual(model.addDraft?.suggestedZone, .oral)
        model.dismissAddSheet()
        XCTAssertNil(model.addDraft)
    }

    // MARK: - Helpers

    private func waitUntil(
        timeout: TimeInterval = 2,
        _ condition: @escaping () -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() && Date() < deadline {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
    }
}
