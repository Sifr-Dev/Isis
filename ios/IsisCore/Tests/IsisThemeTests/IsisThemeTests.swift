import XCTest
@testable import IsisTheme

final class IsisThemeTests: XCTestCase {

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
        for (name, palette) in [("light", IsisPalette.light), ("dark", IsisPalette.dark)] {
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
        for palette in [IsisPalette.light, IsisPalette.dark] {
            XCTAssertNotEqual(palette.surface, palette.background)
            XCTAssertNotEqual(palette.surfaceSubtle, palette.surface)
            XCTAssertGreaterThan(
                palette.background.contrastRatio(against: palette.surface), 1.0
            )
        }
    }

    func testDangerAndAmberStayDistinctFromTheBodyText() {
        for palette in [IsisPalette.light, IsisPalette.dark] {
            XCTAssertNotEqual(palette.danger, palette.textPrimary)
            XCTAssertNotEqual(palette.amber, palette.textPrimary)
            XCTAssertGreaterThan(palette.danger.contrastRatio(against: palette.dangerContainer), 1.1)
        }
    }

    // MARK: - Mode resolution

    func testSystemModeFollowsTheSystemAppearance() {
        XCTAssertEqual(IsisPalette.resolve(mode: .system, systemDark: true), .dark)
        XCTAssertEqual(IsisPalette.resolve(mode: .system, systemDark: false), .light)
    }

    func testExplicitModesOverrideTheSystemAppearance() {
        XCTAssertEqual(IsisPalette.resolve(mode: .light, systemDark: true), .light)
        XCTAssertEqual(IsisPalette.resolve(mode: .dark, systemDark: false), .dark)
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
        let styles = IsisTypography.all.map(\.style)
        for style in styles {
            XCTAssertLessThan(style.size, style.lineHeight)
        }
        XCTAssertLessThan(IsisTypography.labelSmall.size, IsisTypography.bodySmall.size)
        XCTAssertLessThan(IsisTypography.bodySmall.size, IsisTypography.titleMedium.size)
        XCTAssertLessThan(IsisTypography.titleMedium.size, IsisTypography.titleLarge.size)
    }

    func testSpacingAndRadiusStepsArePositiveAndOrdered() {
        let spacing = [
            IsisSpacing.xxs, IsisSpacing.xs, IsisSpacing.s, IsisSpacing.m,
            IsisSpacing.l, IsisSpacing.xl, IsisSpacing.xxl, IsisSpacing.screen,
            IsisSpacing.section, IsisSpacing.page
        ]
        XCTAssertEqual(spacing, spacing.sorted())
        XCTAssertTrue(spacing.allSatisfy { $0 > 0 })

        let radii = [
            IsisRadius.tag, IsisRadius.control, IsisRadius.button,
            IsisRadius.card, IsisRadius.sheet
        ]
        XCTAssertEqual(radii, radii.sorted())
    }

    // MARK: - Dynamic Type

    func testScaleFactorsAreMonotonicAndDefaultToTheAndroidSizes() {
        let factors = IsisDynamicType.allCases.map(IsisTypeScaling.factor(for:))
        XCTAssertEqual(factors, factors.sorted())
        XCTAssertEqual(IsisTypeScaling.factor(for: .large), 1.0)
        for size in IsisDynamicType.allCases where size.isAccessibilitySize {
            XCTAssertGreaterThanOrEqual(IsisTypeScaling.factor(for: size), 1.6,
                                        "accessibility sizes must be materially larger")
        }
    }

    func testEveryTokenScalesWithoutLosingItsWeightOrRatio() {
        let factor = IsisTypeScaling.factor(for: .accessibility3)
        for (name, style) in IsisTypography.all {
            let scaled = style.scaled(by: factor)
            XCTAssertEqual(scaled.weight, style.weight, name)
            XCTAssertEqual(scaled.size, style.size * factor, accuracy: 0.0001, name)
            XCTAssertEqual(scaled.lineHeight, style.lineHeight * factor, accuracy: 0.0001, name)
            XCTAssertLessThan(scaled.size, scaled.lineHeight, "\(name) keeps a positive leading")
        }
    }

    func testAccessibilitySizesAreFlagged() {
        XCTAssertFalse(IsisDynamicType.large.isAccessibilitySize)
        XCTAssertTrue(IsisDynamicType.accessibility1.isAccessibilitySize)
        XCTAssertTrue(IsisDynamicType.accessibility5.isAccessibilitySize)
    }

    // MARK: - Palette match with the Android source

    /// Guards the ported tokens against accidental edits: these are the exact
    /// Compose values from `IsisPalette`.
    func testPortedTokensMatchTheAndroidPalette() {
        XCTAssertEqual(IsisPalette.light.background.description, "#F7F7F5")
        XCTAssertEqual(IsisPalette.light.primary.description, "#1E5B41")
        XCTAssertEqual(IsisPalette.light.outline.description, "#DFDDD6")
        XCTAssertEqual(IsisPalette.dark.background.description, "#111110")
        XCTAssertEqual(IsisPalette.dark.primary.description, "#56A884")
        XCTAssertEqual(IsisPalette.dark.surface.description, "#191918")
    }
}
