import Foundation

/// Pure countdown arithmetic. Timers are anchored to a wall-clock deadline so
/// ticks, delayed tasks, suspension and process restarts cannot make the
/// countdown drift.
public enum TimerMath {
    public static let minDurationSeconds = 10
    public static let maxDurationSeconds = 24 * 60 * 60

    public static func sanitizeDuration(_ seconds: Int) -> Int {
        min(max(seconds, minDurationSeconds), maxDurationSeconds)
    }

    public static func endTimeFromNow(nowEpochMillis: Int64, durationSeconds: Int) -> Int64 {
        nowEpochMillis + Int64(sanitizeDuration(durationSeconds)) * 1_000
    }

    /// Rounded up so the final sub-second still displays as one second.
    public static func remainingSecondsAt(endEpochMillis: Int64, nowEpochMillis: Int64) -> Int {
        let delta = endEpochMillis - nowEpochMillis
        if delta <= 0 { return 0 }
        let roundedUp = (delta + 999) / 1_000
        return Int(min(roundedUp, Int64(Int.max)))
    }

    public static func resumedEndTime(nowEpochMillis: Int64, remainingSeconds: Int) -> Int64 {
        nowEpochMillis + Int64(max(remainingSeconds, 0)) * 1_000
    }

    public static func extendedEndTime(
        endEpochMillis: Int64,
        nowEpochMillis: Int64,
        extraSeconds: Int
    ) -> Int64 {
        max(endEpochMillis, nowEpochMillis) + Int64(max(extraSeconds, 0)) * 1_000
    }

    public static func progress(totalSeconds: Int, remainingSeconds: Int) -> Double {
        if totalSeconds <= 0 { return 1 }
        let clamped = min(max(remainingSeconds, 0), totalSeconds)
        let elapsed = totalSeconds - clamped
        return min(max(Double(elapsed) / Double(totalSeconds), 0), 1)
    }

    /// Locale-independent, Latin, colon-separated digits for tabular numerals.
    public static func formatSeconds(_ seconds: Int) -> String {
        let safe = max(seconds, 0)
        let hours = safe / 3_600
        let minutes = (safe % 3_600) / 60
        let secs = safe % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, secs)
            : String(format: "%02d:%02d", minutes, secs)
    }
}
