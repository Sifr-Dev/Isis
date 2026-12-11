import XCTest
@testable import IsisDomain

final class ReminderScheduleTests: XCTestCase {
    private let utc = TimeZone(identifier: "UTC")!

    private func instant(_ text: String, in zone: TimeZone? = nil) -> Date {
        let parts = text.split(separator: "T")
        let dateParts = parts[0].split(separator: "-").map { Int($0)! }
        let timeParts = parts[1].split(separator: ":").map { Int($0)! }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone ?? utc
        return calendar.date(from: DateComponents(
            year: dateParts[0], month: dateParts[1], day: dateParts[2],
            hour: timeParts[0], minute: timeParts[1]
        ))!
    }

    func testSameDayWhenTheReminderIsStillAhead() {
        let next = ReminderSchedule.nextTrigger(
            now: instant("2025-01-06T07:00:00"), timeZone: utc, hour: 8, minute: 30)
        XCTAssertEqual(next, instant("2025-01-06T08:30:00"))
    }

    func testNextDayWhenTheReminderAlreadyPassed() {
        let next = ReminderSchedule.nextTrigger(
            now: instant("2025-01-06T09:00:00"), timeZone: utc, hour: 8, minute: 30)
        XCTAssertEqual(next, instant("2025-01-07T08:30:00"))
    }

    func testExactTriggerInstantRollsToTomorrow() {
        let next = ReminderSchedule.nextTrigger(
            now: instant("2025-01-06T22:00:00"), timeZone: utc, hour: 22, minute: 0)
        XCTAssertEqual(next, instant("2025-01-07T22:00:00"))
    }

    func testSpringForwardGapShiftsToTheFirstValidInstant() {
        let zone = TimeZone(identifier: "America/New_York")!
        // 2026-11-17 02:30 does not exist in New York (02:00 -> 03:00).
        let next = ReminderSchedule.nextTrigger(
            now: instant("2026-11-17T12:00:00", in: zone), timeZone: zone, hour: 2, minute: 30)
        XCTAssertEqual(next, instant("2026-11-18T02:30:00", in: zone))
    }

    func testFallBackKeepsTheWallClockTimeOnTheFollowingDay() {
        let zone = TimeZone(identifier: "Europe/Berlin")!
        // 2026-11-17 02:30 occurs twice; the schedule must still advance a day.
        let now = instant("2026-11-17T12:00:00", in: zone)
        let next = ReminderSchedule.nextTrigger(now: now, timeZone: zone, hour: 2, minute: 30)
        XCTAssertEqual(next, instant("2026-11-18T02:30:00", in: zone))
    }

    func testTimeZoneChangeReanchorsToLocalWallClock() {
        let now = instant("2025-01-06T05:00:00")
        let tokyo = ReminderSchedule.nextTrigger(
            now: now, timeZone: TimeZone(identifier: "Asia/Tokyo")!, hour: 8, minute: 30)
        let utcTrigger = ReminderSchedule.nextTrigger(now: now, timeZone: utc, hour: 8, minute: 30)

        // Tokyo is nine hours ahead, so 08:30 Tokyo is 23:30 UTC; at 05:00 UTC
        // that instant has already passed and the next one is a day later.
        XCTAssertEqual(tokyo, instant("2025-01-06T23:30:00"))
        XCTAssertEqual(utcTrigger, instant("2025-01-06T08:30:00"))
    }

    func testOutOfRangeClockValuesAreClamped() {
        let next = ReminderSchedule.nextTrigger(
            now: instant("2025-01-06T00:00:00"), timeZone: utc, hour: 30, minute: 90)
        XCTAssertEqual(next, instant("2025-01-06T23:59:00"))
    }

    func testMillisecondHelperAgreesWithTheDateHelper() {
        let now = instant("2025-01-06T07:00:00")
        let nowMillis = Int64((now.timeIntervalSince1970 * 1_000).rounded())
        XCTAssertEqual(
            ReminderSchedule.nextTriggerMillis(nowEpochMillis: nowMillis, timeZone: utc, hour: 8, minute: 30),
            Int64((ReminderSchedule.nextTrigger(now: now, timeZone: utc, hour: 8, minute: 30)
                .timeIntervalSince1970 * 1_000).rounded())
        )
    }
}

