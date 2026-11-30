import Foundation
import IsisDomain
import UserNotifications

public enum NotificationPermission: String, Sendable {
    case notDetermined
    case authorized
    case denied
}

/// The app's notification seam.
///
/// Android owns scheduling through `AlarmManager` plus a foreground service; iOS
/// owns it through `UserNotifications`, which is the same capability expressed
/// natively. Keeping it behind a protocol is what lets the model, screens and
/// UI tests run without the system permission prompt.
@MainActor
public protocol NotificationScheduling: AnyObject {
    func currentPermission() async -> NotificationPermission
    /// Requests authorization once; returns the resulting state.
    func requestAuthorization() async -> NotificationPermission
    func registerCategories(copy: AppStrings)
    func scheduleSlotReminder(_ config: ReminderConfig, copy: AppStrings, medicationNames: [String])
    func cancelSlotReminder(_ slot: DaySlot)
    func scheduleAllEnabledReminders(
        _ configs: [ReminderConfig],
        copy: AppStrings,
        namesBySlot: (DaySlot) -> [String]
    )
    func showTestNotification(copy: AppStrings) async -> Bool
    func scheduleTimerCompletion(state: ActiveTimerState, copy: AppStrings, afterSeconds: Int)
    func cancelTimerCompletion()
}

/// Disabled implementation for UI tests and previews: nothing is scheduled and no
/// system prompt is shown.
@MainActor
public final class NotificationSchedulingDisabled: NotificationScheduling {
    public init() {}

    public func currentPermission() async -> NotificationPermission { .denied }
    public func requestAuthorization() async -> NotificationPermission { .denied }
    public func registerCategories(copy: AppStrings) {}
    public func scheduleSlotReminder(_ config: ReminderConfig, copy: AppStrings, medicationNames: [String]) {}
    public func cancelSlotReminder(_ slot: DaySlot) {}
    public func scheduleAllEnabledReminders(
        _ configs: [ReminderConfig],
        copy: AppStrings,
        namesBySlot: (DaySlot) -> [String]
    ) {}
    public func showTestNotification(copy: AppStrings) async -> Bool { false }
    public func scheduleTimerCompletion(state: ActiveTimerState, copy: AppStrings, afterSeconds: Int) {}
    public func cancelTimerCompletion() {}
}

/// Production scheduler backed by `UNUserNotificationCenter`.
@MainActor
public final class UserNotificationScheduler: NotificationScheduling {
    public static let slotCategory = "ISIS_SLOT_REMINDER"
    public static let completeSlotAction = "ISIS_COMPLETE_SLOT"
    public static let timerCategory = "ISIS_TIMER_ALERT"
    static let slotIdentifierPrefix = "isis.slot."
    static let timerIdentifier = "isis.timer.completion"
    static let testIdentifier = "isis.test"

    private let center: UNUserNotificationCenter
    private var registeredLanguage: AppLanguage?

    public init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    // MARK: - Permission

    public func currentPermission() async -> NotificationPermission {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return .authorized
        case .denied: return .denied
        case .notDetermined: return .notDetermined
        @unknown default: return .denied
        }
    }

    public func requestAuthorization() async -> NotificationPermission {
        let current = await currentPermission()
        guard current == .notDetermined else { return current }
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            return granted ? .authorized : .denied
        } catch {
            return .denied
        }
    }

    // MARK: - Categories

    public func registerCategories(copy: AppStrings) {
        guard registeredLanguage != copy.language else { return }
        registeredLanguage = copy.language

        let complete = UNNotificationAction(
            identifier: Self.completeSlotAction,
            title: copy.channelReminderAction,
            options: []
        )
        let slot = UNNotificationCategory(
            identifier: Self.slotCategory,
            actions: [complete],
            intentIdentifiers: [],
            options: []
        )
        let timer = UNNotificationCategory(
            identifier: Self.timerCategory,
            actions: [],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([slot, timer])
    }

    // MARK: - Daily reminders

    public func scheduleSlotReminder(
        _ config: ReminderConfig,
        copy: AppStrings,
        medicationNames: [String]
    ) {
        let normalized = config.normalized()
        let identifier = Self.slotIdentifierPrefix + normalized.slot.rawValue
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard normalized.enabled else { return }
        guard let content = ReminderContent.forSlot(
            slot: normalized.slot,
            language: copy.language,
            medicationNames: medicationNames
        ) else { return }

        let notification = UNMutableNotificationContent()
        notification.title = content.title
        notification.body = content.body
        notification.sound = .default
        notification.categoryIdentifier = Self.slotCategory
        notification.interruptionLevel = .timeSensitive
        notification.userInfo = ["slot": normalized.slot.rawValue]

        // A repeating calendar trigger fires at this wall-clock time every day in
        // whatever timezone the device is in, so the platform handles DST and
        // travel the way the Android `java.time` arithmetic does.
        var components = DateComponents()
        components.hour = normalized.hour
        components.minute = normalized.minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        center.add(
            UNNotificationRequest(identifier: identifier, content: notification, trigger: trigger),
            withCompletionHandler: nil
        )
    }

    public func cancelSlotReminder(_ slot: DaySlot) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.slotIdentifierPrefix + slot.rawValue])
    }

    public func scheduleAllEnabledReminders(
        _ configs: [ReminderConfig],
        copy: AppStrings,
        namesBySlot: (DaySlot) -> [String]
    ) {
        registerCategories(copy: copy)
        for config in configs {
            if config.enabled {
                scheduleSlotReminder(config, copy: copy, medicationNames: namesBySlot(config.slot))
            } else {
                cancelSlotReminder(config.slot)
            }
        }
    }

    // MARK: - Test notification

    public func showTestNotification(copy: AppStrings) async -> Bool {
        guard await currentPermission() == .authorized else { return false }
        let content = UNMutableNotificationContent()
        content.title = copy.testNotificationTitle
        content.body = copy.testNotificationBody
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        do {
            try await center.add(UNNotificationRequest(
                identifier: Self.testIdentifier,
                content: content,
                trigger: trigger
            ))
            return true
        } catch {
            return false
        }
    }

    // MARK: - Countdown completion

    /// Schedules the alert for the finish line. Called when the timer starts and
    /// re-armed when the app goes to the background, so the alert is close to the
    /// deadline even if iOS suspends the process.
    public func scheduleTimerCompletion(
        state: ActiveTimerState,
        copy: AppStrings,
        afterSeconds: Int
    ) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.timerIdentifier])
        guard !state.isCompleted, afterSeconds > 0 else { return }

        let content = UNMutableNotificationContent()
        content.title = "\(copy.timerCompleteNotificationTitlePrefix): \(state.displayLabel(copy.language))"
        content.body = copy.timerCompleteNotificationBody
        content.sound = .default
        content.categoryIdentifier = Self.timerCategory
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(max(afterSeconds, 1)),
            repeats: false
        )
        center.add(
            UNNotificationRequest(identifier: Self.timerIdentifier, content: content, trigger: trigger),
            withCompletionHandler: nil
        )
    }

    public func cancelTimerCompletion() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.timerIdentifier])
    }
}

// MARK: - Action routing

/// Receives notification taps and the inline "Mark Slot Done" action.
///
/// The delegate must exist before the app finishes launching, so it is a shared
/// singleton installed by the app entry point. It forwards the slot to whichever
/// model is currently live instead of holding a strong reference to one.
public final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationRouter()

    nonisolated(unsafe) public static var completeSlotHandler: (@MainActor (DaySlot) -> Void)?

    public func install() {
        UNUserNotificationCenter.current().delegate = self
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        guard response.actionIdentifier == UserNotificationScheduler.completeSlotAction,
              let raw = info["slot"] as? String,
              let slot = DaySlot(rawValue: raw)
        else { return }
        let handler = Self.completeSlotHandler
        await MainActor.run {
            handler?(slot)
        }
    }
}
