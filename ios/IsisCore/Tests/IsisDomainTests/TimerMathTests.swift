import XCTest
@testable import IsisDomain

final class TimerMathTests: XCTestCase {
    private let second: Int64 = 1_000
    private var minute: Int64 { 60 * second }

    func testDurationsAreClampedToTheSupportedRange() {
        XCTAssertEqual(TimerMath.sanitizeDuration(0), TimerMath.minDurationSeconds)
        XCTAssertEqual(TimerMath.sanitizeDuration(-90), TimerMath.minDurationSeconds)
        XCTAssertEqual(TimerMath.sanitizeDuration(45 * 60), 45 * 60)
        XCTAssertEqual(TimerMath.sanitizeDuration(Int.max), TimerMath.maxDurationSeconds)
    }

    func testEndTimeIsAnchoredToNowPlusDuration() {
        let now: Int64 = 1_800_000_000_000
        XCTAssertEqual(TimerMath.endTimeFromNow(nowEpochMillis: now, durationSeconds: 30 * 60), now + 30 * minute)
    }

    func testRemainingSecondsRoundsUpPartialSeconds() {
        let end: Int64 = 1_000_000
        XCTAssertEqual(TimerMath.remainingSecondsAt(endEpochMillis: end, nowEpochMillis: end - 2_001), 3)
        XCTAssertEqual(TimerMath.remainingSecondsAt(endEpochMillis: end, nowEpochMillis: end), 0)
        XCTAssertEqual(TimerMath.remainingSecondsAt(endEpochMillis: end, nowEpochMillis: end + 5_000), 0)
    }

    func testResumeRebuildsADeadlineFromThePausedRemainder() {
        let now: Int64 = 5_000
        XCTAssertEqual(TimerMath.resumedEndTime(nowEpochMillis: now, remainingSeconds: 12), now + 12 * second)
        XCTAssertEqual(TimerMath.resumedEndTime(nowEpochMillis: now, remainingSeconds: -3), now)
    }

    func testExtendingAddsTimeFromTheLaterOfDeadlineAndNow() {
        let end: Int64 = 100_000
        XCTAssertEqual(TimerMath.extendedEndTime(endEpochMillis: end, nowEpochMillis: 50_000, extraSeconds: 60),
                       end + minute)
        XCTAssertEqual(TimerMath.extendedEndTime(endEpochMillis: end, nowEpochMillis: 200_000, extraSeconds: 60),
                       200_000 + minute)
        XCTAssertEqual(TimerMath.extendedEndTime(endEpochMillis: end, nowEpochMillis: 50_000, extraSeconds: 0), end)
    }

    func testProgressIsBounded() {
        XCTAssertEqual(TimerMath.progress(totalSeconds: 600, remainingSeconds: 600), 0, accuracy: 0.0001)
        XCTAssertEqual(TimerMath.progress(totalSeconds: 600, remainingSeconds: 300), 0.5, accuracy: 0.0001)
        XCTAssertEqual(TimerMath.progress(totalSeconds: 600, remainingSeconds: 0), 1, accuracy: 0.0001)
        XCTAssertEqual(TimerMath.progress(totalSeconds: 600, remainingSeconds: -50), 1, accuracy: 0.0001)
        XCTAssertEqual(TimerMath.progress(totalSeconds: 0, remainingSeconds: 0), 1, accuracy: 0.0001)
    }

    func testFormatSwitchesToHoursOnlyWhenNeeded() {
        XCTAssertEqual(TimerMath.formatSeconds(9 * 60 + 5), "09:05")
        XCTAssertEqual(TimerMath.formatSeconds(-1), "00:00")
        XCTAssertEqual(TimerMath.formatSeconds(3_600), "1:00:00")
        XCTAssertEqual(TimerMath.formatSeconds(2 * 3_600 + 3 * 60 + 4), "2:03:04")
    }

    func testCountdownNeverReportsMoreThanTheTotal() {
        let remaining = TimerMath.remainingSecondsAt(endEpochMillis: 600_000, nowEpochMillis: 0)
        XCTAssertTrue((0...1).contains(TimerMath.progress(totalSeconds: 600, remainingSeconds: remaining)))
    }
}
