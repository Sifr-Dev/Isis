import SwiftUI
import IsisDomain
import IsisData
import NegativeTheme

/// App composition root. Owns the single environment, model and timer for the
/// lifetime of the process.
@MainActor
final class AppComposition {
    let environment: AppEnvironment
    let model: AppModel
    let timer: TimerEngine

    init() {
        let environment = AppEnvironment.live()
        self.environment = environment
        self.model = AppModel(environment: environment)
        self.timer = TimerEngine(
            repository: environment.repository,
            notifications: environment.notifications,
            haptics: environment.haptics
        )
    }
}

@main
struct IsisApp: App {
    private let composition = AppComposition()

    init() {
        // Must be installed before the app finishes launching so notification
        // actions that cold-start the app are routed.
        NotificationRouter.shared.install()
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: composition.model, timer: composition.timer)
        }
    }
}
