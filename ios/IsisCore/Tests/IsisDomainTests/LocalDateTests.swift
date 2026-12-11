import XCTest
@testable import IsisDomain

final class LocalDateTests: XCTestCase {
    func testValidatesCalendarDates() {
        XCTAssertNotNil(LocalDate(year: 2026, month: 11, day: 29))
        XCTAssertNil(LocalDate(year: 2026, month: 2, day: 29))
        XCTAssertNotNil(LocalDate(year: 2028, month: 2, day: 29))
        XCTAssertNil(LocalDate(year: 2026, month: 13, day: 1))
        XCTAssertNil(LocalDate(year: 2026, month: 4, day: 31))
    }

    func testISOStringRoundTrip() {
        let date = LocalDate(year: 2026, month: 11, day: 29)!
        XCTAssertEqual(date.isoString, "2026-11-29")
        XCTAssertEqual(LocalDate(isoString: "2026-11-29"), date)
        XCTAssertNil(LocalDate(isoString: "2026-1-9"))
        XCTAssertNil(LocalDate(isoString: "not-a-date"))
    }

    func testAddingDaysCrossesMonthYearAndLeapBoundaries() {
        XCTAssertEqual(
            LocalDate(year: 2026, month: 12, day: 31)!.adding(days: 1),
            LocalDate(year: 2027, month: 1, day: 1)!
        )
        XCTAssertEqual(
            LocalDate(year: 2028, month: 2, day: 28)!.adding(days: 1),
            LocalDate(year: 2028, month: 2, day: 29)!
        )
        XCTAssertEqual(
            LocalDate(year: 2026, month: 3, day: 1)!.adding(days: -1),
            LocalDate(year: 2026, month: 2, day: 28)!
        )
    }

    func testDayDifferenceMatchesProtocolDayArithmetic() {
        let start = LocalDate(year: 2026, month: 11, day: 25)!
        let today = LocalDate(year: 2026, month: 11, day: 29)!
        XCTAssertEqual(start.days(until: today), 4)
        XCTAssertEqual(today.days(until: start), -4)
    }

    func testTodayUsesTheGivenTimeZone() {
        // 2025-01-06T23:30Z is already 2025-01-06 in Tokyo.
        let instant = Date(timeIntervalSince1970: 1_795_995_000)
        XCTAssertEqual(LocalDate.from(instant, in: TimeZone(identifier: "UTC")!),
                       LocalDate(year: 2026, month: 11, day: 29)!)
        XCTAssertEqual(LocalDate.from(instant, in: TimeZone(identifier: "Asia/Tokyo")!),
                       LocalDate(year: 2026, month: 11, day: 30)!)
    }

    func testCodableUsesISOString() throws {
        let date = LocalDate(year: 2027, month: 3, day: 14)!
        let data = try JSONEncoder().encode([date])
        XCTAssertEqual(String(data: data, encoding: .utf8), "[\"2027-03-14\"]")
        XCTAssertEqual(try JSONDecoder().decode([LocalDate].self, from: data), [date])
    }
}

