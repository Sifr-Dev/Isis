import Foundation
import IsisData
import IsisDomain
import NegativeTheme

/// The app's composition root.
///
/// Everything platform-specific is behind a small protocol so the model and the
/// screens can be exercised in unit tests and previews without a simulator, and
/// so UI tests can run with an in-memory store and no system permission prompts.
@MainActor
public final class AppEnvironment {
    public let repository: RegimenRepository
    public let search: DrugSearching
    public let notifications: NotificationScheduling
    public let haptics: Haptics
    public let now: () -> Date
    public let isUITesting: Bool

    public init(
        repository: RegimenRepository,
        search: DrugSearching,
        notifications: NotificationScheduling,
        haptics: Haptics,
        now: @escaping () -> Date = { Date() },
        isUITesting: Bool = false
    ) {
        self.repository = repository
        self.search = search
        self.notifications = notifications
        self.haptics = haptics
        self.now = now
        self.isUITesting = isUITesting
    }

    /// The production composition. `-isis-ui-test` switches to an ephemeral store
    /// and disables the notification permission prompt so XCUITest never blocks
    /// on a system alert. Explicitly main-actor isolated: static members of a
    /// `@MainActor` type are not implicitly isolated.
    @MainActor
    public static func live() -> AppEnvironment {
        let arguments = ProcessInfo.processInfo.arguments
        let uiTesting = arguments.contains("-isis-ui-test")

        let store: KeyValueStore = uiTesting
            ? InMemoryKeyValueStore()
            : FileKeyValueStore.defaultStore()

        return AppEnvironment(
            repository: RegimenRepository(store: store),
            search: LiveDrugSearch(session: .isisDefault),
            notifications: uiTesting ? NotificationSchedulingDisabled() : UserNotificationScheduler(),
            haptics: UIKitHaptics(),
            isUITesting: uiTesting
        )
    }

    /// Deterministic environment for tests and previews.
    @MainActor
    public static func preview(
        store: KeyValueStore = InMemoryKeyValueStore(),
        search: DrugSearching = StubDrugSearch(results: []),
        notifications: NotificationScheduling? = nil,
        haptics: Haptics? = nil,
        now: @escaping () -> Date = { Date() }
    ) -> AppEnvironment {
        // Default-argument expressions are evaluated outside the main actor, so
        // the @MainActor adapters are constructed here instead of in the
        // parameter list.
        AppEnvironment(
            repository: RegimenRepository(store: store),
            search: search,
            notifications: notifications ?? NotificationSchedulingDisabled(),
            haptics: haptics ?? NoopHaptics(),
            now: now
        )
    }
}

// MARK: - Search seam

public protocol DrugSearching: Sendable {
    func search(_ query: String) async -> Result<[DrugSearchResult], DrugSearchError>
}

/// URLSession-backed implementation of the portable `DrugSearchService`.
public struct LiveDrugSearch: DrugSearching {
    private let session: URLSession

    public init(session: URLSession) {
        self.session = session
    }

    public func search(_ query: String) async -> Result<[DrugSearchResult], DrugSearchError> {
        let service = DrugSearchService { url in
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 9
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("IsisHealthCompanion/1.1 (iOS)", forHTTPHeaderField: "User-Agent")

            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw URLError(.badServerResponse)
            }
            return data
        }
        return await service.search(query)
    }
}

public struct StubDrugSearch: DrugSearching {
    public var results: [DrugSearchResult]
    public var error: DrugSearchError?
    public var delayNanoseconds: UInt64

    public init(
        results: [DrugSearchResult],
        error: DrugSearchError? = nil,
        delayNanoseconds: UInt64 = 0
    ) {
        self.results = results
        self.error = error
        self.delayNanoseconds = delayNanoseconds
    }

    public func search(_ query: String) async -> Result<[DrugSearchResult], DrugSearchError> {
        if delayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: delayNanoseconds)
        }
        if let error { return .failure(error) }
        return .success(results)
    }
}

extension URLSession {
    /// Short timeouts keep the offline error state responsive, matching the
    /// Android service's 9-second connect/read budget.
    static let isisDefault: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 9
        configuration.timeoutIntervalForResource = 18
        configuration.waitsForConnectivity = false
        // Drug search never carries credentials and is not cached across users.
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }()
}
