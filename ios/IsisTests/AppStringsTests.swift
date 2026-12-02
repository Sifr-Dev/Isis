import XCTest
@testable import Isis
import IsisDomain
import IsisTheme

/// Guardrails for the in-app language switch. The Android app ships
/// `values/strings.xml` plus `values-ar/strings.xml`; these tests fail if an
/// Arabic string is missing, left in English, or accidentally emptied.
final class AppStringsTests: XCTestCase {
    private let english = AppStrings(.en)
    private let arabic = AppStrings(.ar)

    private func containsArabic(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x0600...0x06FF).contains(Int($0.value)) }
    }

    func testEveryLocalizationSampleHasBothLanguages() {
        XCTAssertFalse(AppStrings.localizationSamples.isEmpty)
        for sample in AppStrings.localizationSamples {
            XCTAssertFalse(sample.english.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                           "missing English copy: \(sample)")
            XCTAssertFalse(sample.arabic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                           "missing Arabic copy: \(sample)")
            XCTAssertNotEqual(sample.english, sample.arabic,
                              "untranslated copy: \(sample.english)")
        }
    }

    func testArabicSamplesAreActuallyArabic() {
        for sample in AppStrings.localizationSamples {
            XCTAssertTrue(containsArabic(sample.arabic),
                          "Arabic copy has no Arabic script: \(sample.arabic)")
        }
    }

    func testEnglishSamplesHaveNoArabicScript() {
        for sample in AppStrings.localizationSamples {
            XCTAssertFalse(containsArabic(sample.english),
                           "English copy leaked Arabic script: \(sample.english)")
        }
    }

    /// Spot-checks against the Android resource files so the two platforms say
    /// the same thing, not just something.
    func testCopyMatchesTheAndroidResourceStrings() {
        XCTAssertEqual(english.appName, "Isis")
        XCTAssertEqual(arabic.appName, "إيزيس")
        XCTAssertEqual(english.disclaimerAccept, "I understand and accept")
        XCTAssertEqual(arabic.disclaimerAccept, "أفهم وأوافق")
        XCTAssertEqual(english.emptyTodayTitle, "No doses scheduled")
        XCTAssertEqual(arabic.emptyTodayTitle, "لا توجد جرعات مجدولة")
        XCTAssertEqual(english.tabMedications, "Drugs")
        XCTAssertEqual(arabic.tabMedications, "الأدوية")
        XCTAssertEqual(english.settingsPrivacyOpen, "Read full notice")
        XCTAssertEqual(arabic.settingsPrivacyOpen, "قراءة الإشعار الكامل")
        XCTAssertEqual(english.channelReminderAction, "Mark Slot Done")
        XCTAssertEqual(arabic.channelReminderAction, "تحديد الكل كمكتمل")
    }

    func testSlotAndZoneLabelsMatchTheDomainContract() {
        for slot in DaySlot.allCases {
            XCTAssertEqual(english.slotsLabel.isEmpty, false)
            XCTAssertFalse(slot.title(.en).isEmpty)
            XCTAssertFalse(slot.title(.ar).isEmpty)
            XCTAssertTrue(containsArabic(slot.title(.ar)))
        }
        for zone in TargetZone.allCases {
            XCTAssertTrue(containsArabic(zone.label(.ar)))
            XCTAssertFalse(containsArabic(zone.label(.en)))
        }
    }

    func testFormattedCopyKeepsDigitsReadable() {
        XCTAssertEqual(english.protocolDay(4), "Day 4")
        XCTAssertEqual(arabic.protocolDay(4), "اليوم 4")
        XCTAssertEqual(english.courseLimitReached(7), "Course limit reached (7 days). Discontinue application.")
        XCTAssertTrue(arabic.courseLimitReached(7).contains("7"))
        XCTAssertEqual(english.waitTimerButton(45), "Start 45m Wait Timer")
        XCTAssertTrue(arabic.waitTimerButton(45).contains("45"))
    }

    func testAccessibilityLabelsAreLocalised() {
        let labels = [
            english.cdToggleDose, english.cdOpenJournal, english.cdRemoveMedication,
            english.cdChangeLanguage, english.cdChangeTheme, english.cdClearFilter,
            english.cdPauseResume, english.cdDismissTimer, english.cdTimerProgress,
            english.cdAddMedication
        ]
        XCTAssertTrue(labels.allSatisfy { !$0.isEmpty })
        XCTAssertTrue(labels.allSatisfy { !containsArabic($0) })

        let arabicLabels = [
            arabic.cdToggleDose, arabic.cdOpenJournal, arabic.cdRemoveMedication,
            arabic.cdChangeLanguage, arabic.cdChangeTheme, arabic.cdClearFilter,
            arabic.cdPauseResume, arabic.cdDismissTimer, arabic.cdTimerProgress,
            arabic.cdAddMedication
        ]
        XCTAssertTrue(arabicLabels.allSatisfy(containsArabic))
    }

    func testLanguageMetadataDrivesRightToLeftLayout() {
        XCTAssertTrue(AppStrings(.ar).language.isRightToLeft)
        XCTAssertFalse(AppStrings(.en).language.isRightToLeft)
        XCTAssertEqual(english.languageSwapLabel, "عربي")
        XCTAssertEqual(arabic.languageSwapLabel, "EN")
    }
}
