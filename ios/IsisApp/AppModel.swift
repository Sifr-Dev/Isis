import Foundation
import IsisData
import IsisDomain
import NegativeTheme

public enum MainTab: String, CaseIterable, Identifiable, Sendable {
    case today
    case timers
    case medications
    case settings

    public var id: String { rawValue }
}

/// The state of the drug-search field. Four explicit states, so the UI can show
/// the Android loading / error / empty branches without inventing a fifth.
public enum SearchPhase: Equatable {
    case idle
    case loading
    case results([DrugSearchResult])
    case empty(String)
    case failed(String)
}

/// What the journal sheet was opened from.
public struct JournalPayload: Identifiable, Equatable {
    public let id = UUID()
    public let titleEn: String
    public let titleAr: String
    public let monograph: DrugMonograph
    /// The search hit that can be added to the regimen, when opened from search.
    public let addSource: DrugSearchResult?

    public var canAddToRegimen: Bool { addSource != nil }
}

/// The prefilled state of the add-medication sheet.
public struct AddMedicationDraft: Identifiable, Equatable {
    public let id = UUID()
    public let nameEn: String
    public let nameAr: String
    public let genericName: String
    public let suggestedZone: TargetZone
    public let monograph: DrugMonograph

    public static func from(searchResult: DrugSearchResult) -> AddMedicationDraft {
        AddMedicationDraft(
            nameEn: searchResult.titleEn,
            nameAr: searchResult.titleAr,
            genericName: searchResult.genericName,
            suggestedZone: searchResult.suggestedZone,
            monograph: searchResult.monograph
        )
    }

    public static func empty() -> AddMedicationDraft {
        AddMedicationDraft(
            nameEn: "",
            nameAr: "",
            genericName: "",
            suggestedZone: .oral,
            monograph: DrugMonograph(sourceAuthority: "User Custom Entry")
        )
    }
}

/// Observable application state and the actions every screen calls.
///
/// The model owns no SwiftUI types: it is unit-testable, and the views stay a
/// thin rendering of this contract. Mutations bump `revision` so derived,
/// repository-backed lists refresh exactly when the Android `refreshTick` does.
@MainActor
public final class AppModel: ObservableObject {
    public let environment: AppEnvironment
    public var repository: RegimenRepository { environment.repository }

    @Published public private(set) var language: AppLanguage
    @Published public private(set) var themeMode: ThemeMode
    @Published public private(set) var disclaimerAccepted: Bool
    @Published public var tab: MainTab = .today
    @Published public private(set) var revision = 0
    @Published public var journal: JournalPayload?
    @Published public var addDraft: AddMedicationDraft?
    @Published public var searchQuery = ""
    @Published public private(set) var searchPhase: SearchPhase = .idle
    @Published public private(set) var notificationPermission: NotificationPermission = .notDetermined

    private var searchTask: Task<Void, Never>?

    public init(environment: AppEnvironment) {
        self.environment = environment
        self.language = environment.repository.getLanguage()
        self.themeMode = ThemeMode(rawValue: environment.repository.getThemePreference().rawValue) ?? .system
        self.disclaimerAccepted = environment.repository.hasAcceptedDisclaimer()

        NotificationRouter.completeSlotHandler = { [weak self] slot in
            self?.completeSlotFromNotification(slot)
        }
    }

    public var copy: AppStrings { AppStrings(language) }
    public var isRightToLeft: Bool { language.isRightToLeft }

    // MARK: - Derived state

    public var medications: [MedicationItem] {
        _ = revision
        return repository.getMedications()
    }

    public var checklist: [ChecklistEntry] {
        _ = revision
        return repository.getDailyChecklist(onDate: today)
    }

    public var reminders: [ReminderConfig] {
        _ = revision
        return repository.getAllReminders()
    }

    public var startDate: LocalDate {
        _ = revision
        return repository.getStartDate()
    }

    public var protocolDay: Int {
        _ = revision
        return repository.getCurrentProtocolDay(onDate: today)
    }

    public var vibrationEnabled: Bool {
        _ = revision
        return repository.isVibrationEnabled()
    }

    public var today: LocalDate {
        LocalDate.from(environment.now(), in: .current)
    }

    /// Mirror of the Android `TodayChecklistScreen` derived values: expired
    /// courses are excluded from the progress fraction.
    public var todayProgress: (completed: Int, total: Int) {
        let active = checklist.filter { !$0.isCourseExpired }
        return (active.filter(\.isCompleted).count, active.count)
    }

    // MARK: - Lifecycle

    /// Called once when the root view appears.
    public func start() async {
        environment.notifications.registerCategories(copy: copy)
        refreshSchedules()
        notificationPermission = await environment.notifications.currentPermission()
        if notificationPermission == .notDetermined && disclaimerAccepted {
            await requestNotificationPermission()
        }
    }

    public func handleScenePhaseActive() {
        revision += 1
        refreshSchedules()
        Task { notificationPermission = await environment.notifications.currentPermission() }
    }

    public func requestNotificationPermission() async {
        notificationPermission = await environment.notifications.requestAuthorization()
    }

    // MARK: - Disclaimer

    public func acceptDisclaimer() {
        repository.setDisclaimerAccepted(true)
        disclaimerAccepted = true
        Task { await requestNotificationPermission() }
    }

    public func reopenDisclaimer() {
        disclaimerAccepted = false
    }

    // MARK: - Language and theme

    public func toggleLanguage() {
        setLanguage(language == .en ? .ar : .en)
    }

    public func setLanguage(_ language: AppLanguage) {
        repository.setLanguage(language)
        self.language = language
        environment.notifications.registerCategories(copy: copy)
        // Reminder bodies are localised at scheduling time, so refresh them.
        refreshSchedules()
        revision += 1
    }

    public func cycleTheme() {
        setThemeMode(themeMode.next)
    }

    public func setThemeMode(_ mode: ThemeMode) {
        repository.setThemePreference(ThemePreference.from(code: mode.rawValue))
        themeMode = mode
        revision += 1
    }

    // MARK: - Checklist actions

    public func toggle(entryKey: String) {
        repository.toggleEntryCompletion(entryKey, onDate: today)
        environment.haptics.timerCompleted()
        revision += 1
        // iOS keeps the copy a repeating notification was created with, so the
        // pending reminders must be re-armed when the checklist changes.
        refreshSchedules()
    }

    public func resetToday() {
        repository.clearTodayChecklist(onDate: today)
        revision += 1
        refreshSchedules()
    }

    public func completeSlotFromNotification(_ slot: DaySlot) {
        repository.markSlotCompleted(slot, onDate: today)
        revision += 1
        refreshSchedules()
    }

    // MARK: - Medication actions

    public func saveMedication(_ item: MedicationItem) {
        repository.addOrUpdateMedication(item)
        addDraft = nil
        tab = .today
        refreshSchedules()
        revision += 1
    }

    public func removeMedication(_ id: String) {
        repository.removeMedication(id)
        refreshSchedules()
        revision += 1
    }

    public func openJournal(for medication: MedicationItem) {
        journal = JournalPayload(
            titleEn: medication.nameEn,
            titleAr: medication.nameAr,
            monograph: medication.monograph,
            addSource: nil
        )
    }

    public func openJournal(for result: DrugSearchResult) {
        journal = JournalPayload(
            titleEn: result.titleEn,
            titleAr: result.titleAr,
            monograph: result.monograph,
            addSource: result
        )
    }

    public func addFromJournal() {
        guard let source = journal?.addSource else { return }
        journal = nil
        addDraft = .from(searchResult: source)
    }

    public func startAddingCustomMedication() {
        addDraft = .empty()
    }

    public func startAdding(from result: DrugSearchResult) {
        addDraft = .from(searchResult: result)
    }

    public func dismissAddSheet() {
        addDraft = nil
    }

    public func dismissJournal() {
        journal = nil
    }

    // MARK: - Search

    public func submitSearch() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        searchQuery = query
        searchTask?.cancel()
        searchPhase = .loading
        searchTask = Task { [weak self] in
            guard let self else { return }
            let result = await self.environment.search.search(query)
            guard !Task.isCancelled else { return }
            switch result {
            case .success(let hits):
                self.searchPhase = hits.isEmpty ? .empty(query) : .results(hits)
            case .failure(let error):
                self.searchPhase = .failed(error.errorDescription ?? "Network error")
            }
        }
    }

    public func clearSearch() {
        searchTask?.cancel()
        searchTask = nil
        searchQuery = ""
        searchPhase = .idle
    }

    // MARK: - Settings actions

    public func setStartDate(_ date: LocalDate) {
        repository.setStartDate(date)
        refreshSchedules()
        revision += 1
    }

    public func saveReminder(_ config: ReminderConfig) {
        repository.saveReminderConfig(config)
        refreshSchedules()
        revision += 1
    }

    public func setVibrationEnabled(_ enabled: Bool) {
        repository.setVibrationEnabled(enabled)
        revision += 1
    }

    public func sendTestNotification() async {
        notificationPermission = await environment.notifications.currentPermission()
        _ = await environment.notifications.showTestNotification(copy: copy)
    }

    // MARK: - Scheduling

    /// Recomputes every reminder's content from the current regimen. Android does
    /// this after any mutation; iOS needs it because repeating notifications keep
    /// the copy they were created with.
    public func refreshSchedules() {
        let entries = checklist
        environment.notifications.scheduleAllEnabledReminders(
            reminders,
            copy: copy,
            namesBySlot: { slot in
                entries
                    .filter { $0.slot == slot && !$0.isCourseExpired && !$0.isCompleted }
                    .map { $0.medication.displayName(language) }
            }
        )
    }

    // MARK: - Preview/test helpers

    /// Sets state directly in tests without touching the system.
    public func setSearchPhaseForTesting(_ phase: SearchPhase) {
        searchPhase = phase
    }

    public func refreshForTesting() {
        revision += 1
    }
}

extension Notification.Name {
    static let isisCompleteSlot = Notification.Name("isis.complete.slot")
}
