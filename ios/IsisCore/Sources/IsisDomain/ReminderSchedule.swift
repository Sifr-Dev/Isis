import Foundation

/// Computes the next daily reminder instant in a specific zone.
///
/// Calendar date arithmetic (not fixed 24-hour offsets) means daylight-saving
/// transitions, timezone changes and month boundaries follow platform rules. A
/// wall-clock time that does not exist on a spring-forward day shifts to the
/// first valid instant (for example 02:30 -> 03:30), mirroring the Android
/// `java.time` implementation.
public enum ReminderSchedule {
    public static func nextTrigger(
        now: Date,
        timeZone: TimeZone,
        hour: Int,
        minute: Int
    ) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let safeHour = min(max(hour, 0), 23)
        let safeMinute = min(max(minute, 0), 59)

        let today = calendar.dateComponents([.year, .month, .day], from: now)
        if let candidate = calendar.date(from: DateComponents(
            year: today.year,
            month: today.month,
            day: today.day,
            hour: safeHour,
            minute: safeMinute
        )), candidate > now {
            return candidate
        }

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now)
            .flatMap { calendar.dateComponents([.year, .month, .day], from: $0) } ?? today
        if let candidate = calendar.date(from: DateComponents(
            year: tomorrow.year,
            month: tomorrow.month,
            day: tomorrow.day,
            hour: safeHour,
            minute: safeMinute
        )) {
            return candidate
        }

        // Unreachable for valid components; fallback preserves the 24-hour step.
        return now.addingTimeInterval(24 * 60 * 60)
    }

    public static func nextTriggerMillis(
        nowEpochMillis: Int64,
        timeZone: TimeZone,
        hour: Int,
        minute: Int
    ) -> Int64 {
        let now = Date(timeIntervalSince1970: Double(nowEpochMillis) / 1_000)
        let next = nextTrigger(now: now, timeZone: timeZone, hour: hour, minute: minute)
        return Int64((next.timeIntervalSince1970 * 1_000).rounded())
    }
}
