import XCTest
@testable import NegativeTheme

final class NegativeThemeTests: XCTestCase {

    // MARK: - Colour maths

    func testHexParsingHandlesSixAndEightDigitValues() {
        let six = RGBA(hex: 0x1E5B41)
        XCTAssertEqual(six.alpha, 1)
        XCTAssertEqual(six.description, "#1E5B41")

        let eight = RGBA(hex: 0x801E5B41)
        XCTAssertEqual(eight.alpha, 128.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(eight.description, "#1E5B41")
    }

    func testBlackOnWhiteIsTheMaximumContrast() {
        let black = RGBA(hex: 0x000000)
        let white = RGBA(hex: 0xFFFFFF)
        XCTAssertEqual(black.contrastRatio(against: white), 21, accuracy: 0.01)
        XCTAssertEqual(white.contrastRatio(against: black), 21, accuracy: 0.01)
    }

    func testContrastIsSymmetric() {
        let a = RGBA(hex: 0x5D5C57)
        let b = RGBA(hex: 0xF7F7F5)
        XCTAssertEqual(a.contrastRatio(against: b), b.contrastRatio(against: a), accuracy: 0.0001)
    }

    // MARK: - Accessibility guarantees

    /// Every text/background pair in both palettes must meet WCAG AA for normal
    /// text (4.5:1). This is the automated half of the accessibility contract;
    /// VoiceOver labels are covered by the UI tests.
    func testEveryTextPairMeetsWCAGAA() {
        for (name, palette) in [("light", NegativePalette.light), ("dark", NegativePalette.dark)] {
            for pair in palette.textPairs {
                let ratio = pair.foreground.contrastRatio(against: pair.background)
                let required = pair.isLargeText ? 3.0 : 4.5
                XCTAssertGreaterThanOrEqual(
                    ratio, required,
                    "\(name): \(pair.foreground) on \(pair.background) is \(ratio):1"
                )
            }
        }
    }

    func testSurfacesAreDistinguishableFromTheBackground() {
        for palette in [NegativePalette.light, NegativePalette.dark] {
            XCTAssertNotEqual(palette.surface, palette.background)
            XCTAssertNotEqual(palette.surfaceSubtle, palette.surface)
            XCTAssertGreaterThan(
                palette.background.contrastRatio(against: palette.surface), 1.0
            )
        }
    }

    func testDangerAndAmberStayDistinctFromTheBodyText() {
        for palette in [NegativePalette.light, NegativePalette.dark] {
            XCTAssertNotEqual(palette.danger, palette.textPrimary)
            XCTAssertNotEqual(palette.amber, palette.textPrimary)
            XCTAssertGreaterThan(palette.danger.contrastRatio(against: palette.dangerContainer), 1.1)
        }
    }

    // MARK: - Mode resolution

    func testSystemModeFollowsTheSystemAppearance() {
        XCTAssertEqual(NegativePalette.resolve(mode: .system, systemDark: true), .dark)
        XCTAssertEqual(NegativePalette.resolve(mode: .system, systemDark: false), .light)
    }

    func testExplicitModesOverrideTheSystemAppearance() {
        XCTAssertEqual(NegativePalette.resolve(mode: .light, systemDark: true), .light)
        XCTAssertEqual(NegativePalette.resolve(mode: .dark, systemDark: false), .dark)
    }

    func testThemeModeCycleMatchesTheAndroidTopBar() {
        XCTAssertEqual(ThemeMode.system.next, .light)
        XCTAssertEqual(ThemeMode.light.next, .dark)
        XCTAssertEqual(ThemeMode.dark.next, .system)
        ThemeMode.allCases.forEach { of in
            XCTAssertEqual(ThemeMode(rawValue: of.rawValue), of)
        }
    }

    // MARK: - Type scale

    func testTypeScaleIsOrderedAndSelfConsistent() {
        let styles = NegativeTypography.all.map(\.style)
        for style in styles {
            XCTAssertLessThan(style.size, style.lineHeight)
        }
        XCTAssertLessThan(NegativeTypography.labelSmall.size, NegativeTypography.bodySmall.size)
        XCTAssertLessThan(NegativeTypography.bodySmall.size, NegativeTypography.titleMedium.size)
        XCTAssertLessThan(NegativeTypography.titleMedium.size, NegativeTypography.titleLarge.size)
    }

    func testSpacingAndRadiusStepsArePositiveAndOrdered() {
        let spacing = [
            NegativeSpacing.xxs, NegativeSpacing.xs, NegativeSpacing.s, NegativeSpacing.m,
            NegativeSpacing.l, NegativeSpacing.xl, NegativeSpacing.xxl, NegativeSpacing.screen,
            NegativeSpacing.section, NegativeSpacing.page
        ]
        XCTAssertEqual(spacing, spacing.sorted())
        XCTAssertTrue(spacing.allSatisfy { $0 > 0 })

        let radii = [
            NegativeRadius.tag, NegativeRadius.control, NegativeRadius.button,
            NegativeRadius.card, NegativeRadius.sheet
        ]
        XCTAssertEqual(radii, radii.sorted())
    }

    // MARK: - Dynamic Type

    func testScaleFactorsAreMonotonicAndDefaultToTheAndroidSizes() {
        let factors = NegativeDynamicType.allCases.map(NegativeTypeScaling.factor(for:))
        XCTAssertEqual(factors, factors.sorted())
        XCTAssertEqual(NegativeTypeScaling.factor(for: .large), 1.0)
        for size in NegativeDynamicType.allCases where size.isAccessibilitySize {
            XCTAssertGreaterThanOrEqual(NegativeTypeScaling.factor(for: size), 1.6,
                                        "accessibility sizes must be materially larger")
        }
    }

    func testEveryTokenScalesWithoutLosingItsWeightOrRatio() {
        let factor = NegativeTypeScaling.factor(for: .accessibility3)
        for (name, style) in NegativeTypography.all {
            let scaled = style.scaled(by: factor)
            XCTAssertEqual(scaled.weight, style.weight, name)
            XCTAssertEqual(scaled.size, style.size * factor, accuracy: 0.0001, name)
            XCTAssertEqual(scaled.lineHeight, style.lineHeight * factor, accuracy: 0.0001, name)
            XCTAssertLessThan(scaled.size, scaled.lineHeight, "\(name) keeps a positive leading")
        }
    }

    func testAccessibilitySizesAreFlagged() {
        XCTAssertFalse(NegativeDynamicType.large.isAccessibilitySize)
        XCTAssertTrue(NegativeDynamicType.accessibility1.isAccessibilitySize)
        XCTAssertTrue(NegativeDynamicType.accessibility5.isAccessibilitySize)
    }

    // MARK: - Palette parity with the Android source

    /// Guards the ported tokens against accidental edits: these are the exact
    /// Compose values from `IsisPalette`.
    func testPortedTokensMatchTheAndroidPalette() {
        XCTAssertEqual(NegativePalette.light.background.description, "#F7F7F5")
        XCTAssertEqual(NegativePalette.light.primary.description, "#1E5B41")
        XCTAssertEqual(NegativePalette.light.outline.description, "#DFDDD6")
        XCTAssertEqual(NegativePalette.dark.background.description, "#111110")
        XCTAssertEqual(NegativePalette.dark.primary.description, "#56A884")
        XCTAssertEqual(NegativePalette.dark.surface.description, "#191918")
    }
}
