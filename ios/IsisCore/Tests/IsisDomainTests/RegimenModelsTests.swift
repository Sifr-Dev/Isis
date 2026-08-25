import XCTest
@testable import IsisDomain

final class RegimenModelsTests: XCTestCase {
    func testMedicationSurvivesAJSONRoundTrip() throws {
        let med = try XCTUnwrap(DefaultRegimenCatalog.defaultMedications().first { $0.slots.count == 2 })
        let data = try JSONEncoder().encode(med)
        let restored = try JSONDecoder().decode(MedicationItem.self, from: data)

        XCTAssertEqual(restored.id, med.id)
        XCTAssertEqual(restored.nameEn, med.nameEn)
        XCTAssertEqual(restored.nameAr, med.nameAr)
        XCTAssertEqual(restored.slots, med.slots)
        XCTAssertEqual(restored.maxDays, med.maxDays)
        XCTAssertEqual(restored.waitTimerMinutes, med.waitTimerMinutes)
        XCTAssertEqual(restored.monograph.indicationsAndUsage, med.monograph.indicationsAndUsage)
    }

    func testUnknownSlotIDsFallBackToMorning() throws {
        let json = #"{"id":"x","nameEn":"X","slots":["bogus"]}"#.data(using: .utf8)!
        let med = try JSONDecoder().decode(MedicationItem.self, from: json)
        XCTAssertEqual(med.slots, [.morning])
    }

    func testMissingMonographIsReplacedWithASafeReference() throws {
        let json = #"{"id":"x","nameEn":"X"}"#.data(using: .utf8)!
        let med = try JSONDecoder().decode(MedicationItem.self, from: json)
        XCTAssertEqual(med.monograph.sourceAuthority, "Clinical Reference")
    }

    func testDisplayHelpersPreferArabicOnlyWhenPresent() throws {
        let med = try XCTUnwrap(DefaultRegimenCatalog.defaultMedications().first)
        XCTAssertEqual(med.displayName(.en), med.nameEn)
        XCTAssertFalse(med.displayName(.ar).isEmpty)

        var noArabic = med
        noArabic.nameAr = "  "
        XCTAssertEqual(noArabic.displayName(.ar), noArabic.nameEn)
    }

    func testEnumLookupsRejectUnknownValues() {
        XCTAssertEqual(DaySlot.fromId("nope"), .morning)
        XCTAssertEqual(DaySlot.fromId("night"), .night)
        XCTAssertNil(DaySlot.fromIdOrNull("nope"))
        XCTAssertEqual(TargetZone.fromId("nope"), .other)
        XCTAssertEqual(AppLanguage.from(code: "fr"), .en)
        XCTAssertEqual(ThemePreference.from(code: nil), .system)
    }

    func testDefaultCatalogIsCompleteAndCoherent() {
        let medications = DefaultRegimenCatalog.defaultMedications()
        XCTAssertGreaterThanOrEqual(medications.count, 5)
        XCTAssertEqual(Set(medications.map(\.id)).count, medications.count)
        for medication in medications {
            XCTAssertFalse(medication.nameEn.isEmpty, "blank English name")
            XCTAssertFalse(medication.nameAr.isEmpty, "blank Arabic name")
            XCTAssertFalse(medication.slots.isEmpty, "no slots for \(medication.id)")
            XCTAssertFalse(medication.instructionsEn.isEmpty, "no instructions for \(medication.id)")
            if let maxDays = medication.maxDays { XCTAssertGreaterThan(maxDays, 0) }
            if let wait = medication.waitTimerMinutes { XCTAssertGreaterThan(wait, 0) }
        }
    }

    func testCoursesWithAHardStopAreAllBounded() throws {
        let corticosteroid = try XCTUnwrap(
            DefaultRegimenCatalog.defaultMedications().first { $0.id == "fusizon_cream" })
        XCTAssertEqual(corticosteroid.maxDays, 7)
        XCTAssertFalse(corticosteroid.safetyNoteEn.isEmpty)
    }

    func testSameRegimenEntryNormalisesNameAndZone() {
        let base = DefaultRegimenCatalog.defaultMedications().first!
        var copy = base
        copy.id = "other"
        copy.nameEn = "  \(base.nameEn.uppercased())  "
        XCTAssertTrue(base.sameRegimenEntryAs(copy))

        copy.targetZone = .oral
        XCTAssertFalse(base.sameRegimenEntryAs(copy))
    }

    func testReminderConfigNormalisesOutOfRangeClockValues() {
        let config = ReminderConfig(slot: .morning, hour: 25, minute: -4, enabled: false)
        XCTAssertEqual(config.normalized().hour, 23)
        XCTAssertEqual(config.normalized().minute, 0)
        XCTAssertFalse(config.normalized().enabled)
        XCTAssertEqual(config.timeLabel, "23:00")
    }
}
