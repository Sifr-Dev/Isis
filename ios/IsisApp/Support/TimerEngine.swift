import Foundation
import IsisData
import IsisDomain
import NegativeTheme

/// The countdown engine.
///
/// Android keeps an active timer alive with a foreground service plus an exact
/// alarm. iOS suspends apps in the background, so the iOS design is:
///
/// * the source of truth is the persisted wall-clock deadline (`endEpochMillis`),
///   exactly like Android's `TimerMath` contract;
/// * a 400 ms in-app ticker only *renders* that deadline while the app is active;
/// * a local notification is armed at the deadline so the alert still arrives
///   when the process is suspended or terminated;
/// * on launch/foreground the remainder is recomputed from the deadline, so a
///   stale in-memory value is never shown.
///
/// The user-visible behaviour (start, pause, resume, +1 minute, stop, completion
/// alert, persisted state across relaunch) matches the Android service.
@MainActor
public final class TimerEngine: ObservableObject {
    @Published public private(set) var state: ActiveTimerState?

    private let repository: RegimenRepository
    private let notifications: NotificationScheduling
    private let haptics: Haptics
    private let now: () -> Date
    private let tickInterval: Duration
    private var ticker: Task<Void, Never>?
    private var copy: AppStrings = AppStrings(.en)

    public init(
        repository: RegimenRepository,
        notifications: NotificationScheduling,
        haptics: Haptics,
        now: @escaping () -> Date = { Date() },
        tickInterval: Duration = .milliseconds(400)
    ) {
        self.repository = repository
        self.notifications = notifications
        self.haptics = haptics
        self.now = now
        self.tickInterval = tickInterval
    }

    public var isActive: Bool { state != nil }

    public func updateCopy(_ copy: AppStrings) {
        self.copy = copy
    }

    /// Restores the persisted timer, recomputing the remainder from the stored
    /// deadline and completing it if the deadline already passed.
    public func syncFromStorage() {
        guard let stored = repository.getActiveTimer() else {
            stopTicker()
            state = nil
            return
        }

        let refreshed: ActiveTimerState
        if stored.isRunning && stored.endEpochMillis > 0 {
            let remaining = TimerMath.remainingSecondsAt(
                endEpochMillis: stored.endEpochMillis,
                nowEpochMillis: nowMillis
            )
            if remaining <= 0 {
                refreshed = ActiveTimerState(
                    id: stored.id,
                    labelEn: stored.labelEn,
                    labelAr: stored.labelAr,
                    totalSeconds: stored.totalSeconds,
                    remainingSeconds: 0,
                    endEpochMillis: 0,
                    isRunning: false,
                    isCompleted: true
                )
            } else {
                var updated = stored
                updated.remainingSeconds = remaining
                refreshed = updated
            }
        } else {
            refreshed = stored
        }

        if refreshed != stored {
            repository.saveActiveTimer(refreshed)
        }
        state = refreshed

        if refreshed.isRunning && !refreshed.isCompleted {
            startTicker()
            armCompletionNotification(after: refreshed.remainingSeconds)
        }
    }

    // MARK: - Commands

    /// Starts (or replaces) a countdown, mirroring `AbsorptionTimerService.startTimer`.
    public func start(id: String, labelEn: String, labelAr: String, durationMinutes: Int) {
        let seconds = TimerMath.sanitizeDuration(durationMinutes * 60)
        let started = ActiveTimerState(
            id: id,
            labelEn: labelEn,
            labelAr: labelAr,
            totalSeconds: seconds,
            remainingSeconds: seconds,
            endEpochMillis: TimerMath.endTimeFromNow(nowEpochMillis: nowMillis, durationSeconds: seconds),
            isRunning: true,
            isCompleted: false
        )
        apply(started)
        startTicker()
        armCompletionNotification(after: seconds)
    }

    public func pauseResume() {
        guard var current = state, !current.isCompleted else { return }
        if current.isRunning {
            let remaining = TimerMath.remainingSecondsAt(
                endEpochMillis: current.endEpochMillis,
                nowEpochMillis: nowMillis
            )
            stopTicker()
            notifications.cancelTimerCompletion()
            current.remainingSeconds = remaining
            current.endEpochMillis = 0
            current.isRunning = false
            apply(current)
        } else {
            let remaining = max(current.remainingSeconds, 0)
            guard remaining > 0 else {
                finish(current)
                return
            }
            current.endEpochMillis = TimerMath.resumedEndTime(
                nowEpochMillis: nowMillis,
                remainingSeconds: remaining
            )
            current.isRunning = true
            current.isCompleted = false
            apply(current)
            startTicker()
            armCompletionNotification(after: remaining)
        }
    }

    public func addMinute() {
        guard var current = state, !current.isCompleted else { return }
        if current.isRunning {
            let end = TimerMath.extendedEndTime(
                endEpochMillis: current.endEpochMillis,
                nowEpochMillis: nowMillis,
                extraSeconds: 60
            )
            current.totalSeconds += 60
            current.endEpochMillis = end
            current.remainingSeconds = TimerMath.remainingSecondsAt(
                endEpochMillis: end,
                nowEpochMillis: nowMillis
            )
            apply(current)
            startTicker()
            armCompletionNotification(after: current.remainingSeconds)
        } else {
            current.totalSeconds += 60
            current.remainingSeconds += 60
            apply(current)
        }
    }

    public func stop() {
        stopTicker()
        notifications.cancelTimerCompletion()
        state = nil
        repository.saveActiveTimer(nil)
    }

    // MARK: - Lifecycle

    /// Called when the app enters the background. The in-app ticker is stopped so
    /// the app consumes no CPU while suspended; the deadline notification keeps
    /// the user-facing promise.
    public func handleDidEnterBackground() {
        guard let current = state, current.isRunning, !current.isCompleted else { return }
        let remaining = TimerMath.remainingSecondsAt(
            endEpochMillis: current.endEpochMillis,
            nowEpochMillis: nowMillis
        )
        stopTicker()
        armCompletionNotification(after: remaining)
    }

    /// Called when the app becomes active again: re-read the deadline and resume.
    public func handleWillEnterForeground() {
        guard let current = state, current.isRunning, !current.isCompleted else {
            syncFromStorage()
            return
        }
        let remaining = TimerMath.remainingSecondsAt(
            endEpochMillis: current.endEpochMillis,
            nowEpochMillis: nowMillis
        )
        if remaining <= 0 {
            finish(current)
            return
        }
        var refreshed = current
        refreshed.remainingSeconds = remaining
        apply(refreshed)
        startTicker()
    }

    // MARK: - Ticking

    private func startTicker() {
        stopTicker()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                do {
                    try await Task.sleep(for: self.tickInterval)
                } catch {
                    return
                }
                guard !Task.isCancelled else { return }
                self.tick()
            }
        }
    }

    private func stopTicker() {
        ticker?.cancel()
        ticker = nil
    }

    private func tick() {
        guard let current = state, current.isRunning, !current.isCompleted else {
            stopTicker()
            return
        }
        let remaining = TimerMath.remainingSecondsAt(
            endEpochMillis: current.endEpochMillis,
            nowEpochMillis: nowMillis
        )
        if remaining <= 0 {
            finish(current)
            return
        }
        if remaining != current.remainingSeconds {
            var updated = current
            updated.remainingSeconds = remaining
            apply(updated)
        }
    }

    // MARK: - Completion

    private func finish(_ current: ActiveTimerState) {
        stopTicker()
        notifications.cancelTimerCompletion()
        let done = ActiveTimerState(
            id: current.id,
            labelEn: current.labelEn,
            labelAr: current.labelAr,
            totalSeconds: current.totalSeconds,
            remainingSeconds: 0,
            endEpochMillis: 0,
            isRunning: false,
            isCompleted: true
        )
        apply(done)
        if repository.isVibrationEnabled() {
            haptics.timerCompleted()
        }
    }

    // MARK: - Helpers

    private func apply(_ newState: ActiveTimerState) {
        state = newState
        repository.saveActiveTimer(newState)
    }

    private func armCompletionNotification(after seconds: Int) {
        guard let current = state else { return }
        notifications.scheduleTimerCompletion(
            state: current,
            copy: copy,
            afterSeconds: seconds
        )
    }

    private var nowMillis: Int64 {
        Int64((now().timeIntervalSince1970 * 1_000).rounded())
    }
}
