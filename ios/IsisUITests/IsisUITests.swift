import XCTest

/// End-to-end UI tests. The app launches with `-isis-ui-test`, which uses an
/// ephemeral in-memory store and a disabled notification scheduler, so each test
/// starts at the first-run notice and never blocks on a system permission alert.
final class IsisUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-isis-ui-test"]
        app.launch()
    }

    override func tearDown() {
        app = nil
        super.tearDown()
    }

    // MARK: - Helpers

    private func acceptDisclaimer() {
        let accept = app.buttons["disclaimer.accept"]
        XCTAssertTrue(accept.waitForExistence(timeout: 10), "first-run notice did not appear")
        // The notice scrolls; the accept button is below the fold on most phones.
        scrollTo(accept, attempts: 8)
        XCTAssertTrue(accept.isHittable, "accept button never became hittable")
        accept.tap()
    }

    /// Identifier lookup across every element type. SwiftUI sometimes exposes a
    /// leaf as `other` rather than `staticText`, and the identifier is what the
    /// test contract actually cares about.
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func scrollTo(_ element: XCUIElement, attempts: Int = 4) {
        var remaining = attempts
        while !element.isHittable && remaining > 0 {
            app.swipeUp()
            remaining -= 1
        }
    }

    // MARK: - Tests

    func testFirstRunGateRequiresAcceptance() {
        XCTAssertTrue(app.staticTexts["disclaimer.title"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["tab.today"].exists, "app must stay behind the notice")

        acceptDisclaimer()

        XCTAssertTrue(app.buttons["tab.today"].waitForExistence(timeout: 5))
        XCTAssertTrue(element("today.progressCount").waitForExistence(timeout: 8))
    }

    func testTogglingADoseAdvancesTheProgressCounter() {
        acceptDisclaimer()
        let progress = element("today.progressCount")
        XCTAssertTrue(progress.waitForExistence(timeout: 8))
        let before = progress.label

        let dose = app.buttons["today.dose.performa_spray_morning"]
        scrollTo(dose)
        XCTAssertTrue(dose.waitForExistence(timeout: 5))
        dose.tap()

        let changed = NSPredicate(format: "label != %@", before)
        expectation(for: changed, evaluatedWith: progress)
        waitForExpectations(timeout: 5)
    }

    func testAllFourTabsAreReachable() {
        acceptDisclaimer()

        app.buttons["tab.timers"].tap()
        XCTAssertTrue(app.staticTexts["timers.title"].waitForExistence(timeout: 5))

        app.buttons["tab.medications"].tap()
        XCTAssertTrue(app.textFields["medications.searchField"].waitForExistence(timeout: 5))

        app.buttons["tab.settings"].tap()
        XCTAssertTrue(app.staticTexts["settings.title"].waitForExistence(timeout: 5))

        app.buttons["tab.today"].tap()
        XCTAssertTrue(element("today.progressCount").waitForExistence(timeout: 8))
    }

    func testLanguageToggleSwitchesToArabicAndBack() {
        acceptDisclaimer()
        let brand = app.staticTexts["brand.name"]
        XCTAssertTrue(brand.waitForExistence(timeout: 5))
        XCTAssertEqual(brand.label, "Isis")

        app.buttons["toolbar.language"].tap()
        let arabic = NSPredicate(format: "label == %@", "إيزيس")
        expectation(for: arabic, evaluatedWith: brand)
        waitForExpectations(timeout: 5)

        app.buttons["toolbar.language"].tap()
        let english = NSPredicate(format: "label == %@", "Isis")
        expectation(for: english, evaluatedWith: brand)
        waitForExpectations(timeout: 5)
    }

    func testStartingAPresetTimerShowsTheCountdownBanner() {
        acceptDisclaimer()
        app.buttons["tab.timers"].tap()

        let start = app.buttons["timers.preset.performa_dry"]
        scrollTo(start)
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()

        let banner = app.descendants(matching: .any).matching(identifier: "timer.banner").firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["banner.countdown"].exists)
    }

    func testCustomMedicationAppearsInTheRegimenAndToday() {
        acceptDisclaimer()
        app.buttons["tab.medications"].tap()

        let customAdd = app.buttons["medications.customAdd"]
        scrollTo(customAdd, attempts: 6)
        XCTAssertTrue(customAdd.waitForExistence(timeout: 5))
        customAdd.tap()

        let nameField = app.textFields["add.nameEn"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("UITest Drug")

        let save = app.buttons["add.save"]
        scrollTo(save)
        save.tap()

        XCTAssertTrue(app.staticTexts["UITest Drug"].waitForExistence(timeout: 5),
                      "saved medication should be listed on Today")
    }

    func testDrugJournalOpensFromADose() {
        acceptDisclaimer()
        let journal = app.buttons["today.journal.performa_spray_morning"]
        scrollTo(journal, attempts: 6)
        XCTAssertTrue(journal.waitForExistence(timeout: 5))
        journal.tap()

        XCTAssertTrue(app.staticTexts["journal.title"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["journal.filter"].exists)
        XCTAssertTrue(app.buttons["journal.close"].exists)
    }

    func testSearchEmptyStateKeepsManualAddAvailable() {
        acceptDisclaimer()
        app.buttons["tab.medications"].tap()

        let field = app.textFields["medications.searchField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        // Submitting from the keyboard triggers the same action as the button
        // and avoids the keyboard covering the search button.
        field.typeText("zzzz-not-a-drug\n")

        // The public FDA/NLM responses vary, so the contract is that the search
        // settles deterministically into results, an empty state with a manual
        // fallback, or an offline error — never an endless spinner.
        let addManually = app.buttons["medications.addManually"]
        let failed = app.staticTexts["medications.error"]
        let anyResult = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "medications.result."))
            .firstMatch

        let deadline = Date().addingTimeInterval(30)
        while Date() < deadline && !addManually.exists && !failed.exists && !anyResult.exists {
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        XCTAssertTrue(
            addManually.exists || failed.exists || anyResult.exists,
            "search must settle in results, an empty state, or an error"
        )
    }
}
