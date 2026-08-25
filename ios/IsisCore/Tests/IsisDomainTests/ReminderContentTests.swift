import XCTest
@testable import IsisDomain

final class ReminderContentTests: XCTestCase {
    func testEnglishReminderNamesTheSlotAndTheDoses() throws {
        let content = try XCTUnwrap(ReminderContent.forSlot(
            slot: .morning,
            language: .en,
            medicationNames: ["Performa", "Gapzy"]
        ))
        XCTAssertTrue(content.title.contains("Morning"))
        XCTAssertEqual(content.body, "Performa • Gapzy")
        XCTAssertEqual(content.actionLabel, "Mark Slot Done")
    }

    func testArabicReminderIsFullyArabic() throws {
        let content = try XCTUnwrap(ReminderContent.forSlot(
            slot: .night,
            language: .ar,
            medicationNames: ["مارفل"]
        ))
        XCTAssertTrue(content.title.contains("قبل النوم"))
        XCTAssertEqual(content.body, "مارفل")
        XCTAssertEqual(content.actionLabel, "تحديد الكل كمكتمل")
    }

    func testNoReminderWhenEveryDoseIsDone() {
        XCTAssertNil(ReminderContent.forSlot(slot: .midday, language: .en, medicationNames: []))
        XCTAssertNil(ReminderContent.forSlot(slot: .midday, language: .en, medicationNames: ["  ", ""]))
    }

    func testLongDoseListsAreTruncatedWithARemainderCount() throws {
        let content = try XCTUnwrap(ReminderContent.forSlot(
            slot: .evening,
            language: .en,
            medicationNames: ["A", "B", "C", "D", "E", "F"]
        ))
        XCTAssertEqual(content.body, "A • B • C • D +2")
        XCTAssertFalse(content.body.contains("E"))
    }

    func testBlankNamesAreDroppedBeforeCounting() throws {
        let content = try XCTUnwrap(ReminderContent.forSlot(
            slot: .evening,
            language: .en,
            medicationNames: ["A", " ", "B"]
        ))
        XCTAssertEqual(content.body, "A • B")
    }
}
