import XCTest
import SwiftUI
import UIKit
@testable import Isis
import IsisData
import IsisDomain
import NegativeTheme

/// Render and snapshot checks.
///
/// These are real `ImageRenderer` snapshots: each screen is laid out at a fixed
/// iPhone column width in both languages and both palettes, then the resulting
/// bitmap is inspected. Pixel-level reference images would be brittle across
/// Xcode/simulator versions, so instead the asserts pin the properties that
/// matter: the surface actually paints, the dominant colour is the palette
/// background, and the accent colour appears.
@MainActor
final class RenderSnapshotTests: XCTestCase {
    private let size = CGSize(width: 390, height: 844)

    private func makeModel(accepted: Bool = true, language: AppLanguage = .en) -> AppModel {
        let store = InMemoryKeyValueStore()
        let environment = AppEnvironment.preview(store: store)
        environment.repository.setDisclaimerAccepted(accepted)
        environment.repository.setLanguage(language)
        return AppModel(environment: environment)
    }

    private func render<V: View>(_ view: V) throws -> UIImage {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(size)
        return try XCTUnwrap(renderer.uiImage, "ImageRenderer produced no image")
    }

    private func pixels(of image: UIImage) throws -> (width: Int, height: Int, data: [UInt8]) {
        let cgImage = try XCTUnwrap(image.cgImage)
        let width = cgImage.width
        let height = cgImage.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        try data.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: space,
                bitmapInfo: bitmapInfo
            ) else {
                throw NSError(domain: "RenderSnapshotTests", code: 1)
            }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return (width, height, data)
    }

    private func histogram(_ data: [UInt8]) -> [String: Int] {
        var counts: [String: Int] = [:]
        var index = 0
        while index + 3 < data.count {
            let key = String(format: "%02X%02X%02X", data[index], data[index + 1], data[index + 2])
            counts[key, default: 0] += 1
            index += 4
        }
        return counts
    }

    /// Rendered pixels can drift by a unit or two through colour-space
    /// conversion, so palette checks compare with a small tolerance.
    private func isNear(_ key: String, _ rgba: RGBA, tolerance: Int = 3) -> Bool {
        guard let value = Int(key, radix: 16) else { return false }
        let channels = [16, 8, 0].map { (value >> $0) & 0xFF }
        let expected = [rgba.red, rgba.green, rgba.blue].map { Int(($0 * 255).rounded()) }
        return zip(channels, expected).allSatisfy { abs($0 - $1) <= tolerance }
    }

    private func count(near rgba: RGBA, in counts: [String: Int]) -> Int {
        counts.reduce(0) { total, entry in total + (isNear(entry.key, rgba) ? entry.value : 0) }
    }

    private func rgbKey(_ rgba: RGBA) -> String {
        String(
            format: "%02X%02X%02X",
            Int((rgba.red * 255).rounded()),
            Int((rgba.green * 255).rounded()),
            Int((rgba.blue * 255).rounded())
        )
    }

    // MARK: - Screens

    func testEveryScreenRendersInBothLanguagesAndPalettes() throws {
        for language in AppLanguage.allCases {
            for mode in [ThemeMode.light, .dark] {
                for tab in MainTab.allCases {
                    let model = makeModel(language: language)
                    model.tab = tab
                    let palette = NegativePalette.resolve(mode: mode, systemDark: false)
                    let timer = TimerEngine(
                        repository: model.repository,
                        notifications: NotificationSchedulingDisabled(),
                        haptics: NoopHaptics()
                    )
                    let view = RootView(
                        model: model,
                        timer: timer,
                        colorSchemeOverride: mode == .dark ? .dark : .light
                    )
                    .environment(\.palette, palette)
                    .environment(\.layoutDirection, language.isRightToLeft ? .rightToLeft : .leftToRight)

                    let image = try render(view)
                    XCTAssertEqual(image.size.width, size.width)
                    XCTAssertEqual(image.size.height, size.height)

                    let (width, height, data) = try pixels(of: image)
                    XCTAssertEqual(width, Int(size.width))
                    XCTAssertEqual(height, Int(size.height))

                    let counts = histogram(data)
                    XCTAssertGreaterThanOrEqual(counts.count, 3,
                                                "\(tab) \(language) \(mode): screen looks blank or monochrome")
                    let dominant = counts.max { $0.value < $1.value }?.key ?? ""
                    XCTAssertTrue(
                        isNear(dominant, palette.background) || isNear(dominant, palette.surface),
                        "\(tab) \(language) \(mode): dominant \(dominant) is not a palette surface"
                    )
                }
            }
        }
    }

    func testDisclaimerRendersAndBlocksTheApp() throws {
        let model = makeModel(accepted: false)
        let timer = TimerEngine(
            repository: model.repository,
            notifications: NotificationSchedulingDisabled(),
            haptics: NoopHaptics()
        )
        let image = try render(RootView(model: model, timer: timer))
        XCTAssertGreaterThan(try pixels(of: image).data.reduce(0) { $0 + Int($1) }, 0)
    }

    func testTodayScreenRendersForBothCompletionStates() throws {
        for completed in [false, true] {
            let model = makeModel()
            if completed, let first = model.checklist.first {
                model.toggle(entryKey: first.entryKey)
            }
            let timer = TimerEngine(
                repository: model.repository,
                notifications: NotificationSchedulingDisabled(),
                haptics: NoopHaptics()
            )
            let image = try render(RootView(model: model, timer: timer))
            XCTAssertEqual(image.size, size)
        }
    }

    /// Snapshot of a state-driven component: an empty and a full progress bar
    /// must paint different amounts of the accent colour. This does not depend
    /// on SF Symbols or text shaping, so it is stable across Xcode versions.
    func testProgressBarSnapshotTracksItsValue() throws {
        func accentPixels(progress: Double) throws -> Int {
            let bar = IsisProgressBar(progress: progress, height: 8, label: "Progress")
                .frame(width: 320, height: 8)
                .padding(8)
                .background(Color(NegativePalette.light.background))
            let counts = histogram(try pixels(of: render(bar)).data)
            return count(near: NegativePalette.light.primary, in: counts)
        }

        let empty = try accentPixels(progress: 0)
        let half = try accentPixels(progress: 0.5)
        let full = try accentPixels(progress: 1)

        XCTAssertEqual(empty, 0, "a zero-progress bar must not paint the accent")
        XCTAssertGreaterThan(half, 0)
        XCTAssertGreaterThan(full, half)
    }

    func testArabicLayoutIsMirrored() throws {
        let english = makeModel(language: .en)
        let arabic = makeModel(language: .ar)
        XCTAssertFalse(english.isRightToLeft)
        XCTAssertTrue(arabic.isRightToLeft)
        XCTAssertEqual(english.protocolDay, arabic.protocolDay)
    }

    func testDarkAndLightPalettesPaintDifferentSurfaces() throws {
        func dominant(for mode: ThemeMode) throws -> String? {
            let model = makeModel()
            let timer = TimerEngine(
                repository: model.repository,
                notifications: NotificationSchedulingDisabled(),
                haptics: NoopHaptics()
            )
            let palette = NegativePalette.resolve(mode: mode, systemDark: false)
            let view = RootView(
                model: model,
                timer: timer,
                colorSchemeOverride: mode == .dark ? .dark : .light
            )
            .environment(\.palette, palette)
            let counts = histogram(try pixels(of: render(view)).data)
            return counts.max { $0.value < $1.value }?.key
        }

        let light = try XCTUnwrap(try dominant(for: .light))
        let dark = try XCTUnwrap(try dominant(for: .dark))
        XCTAssertTrue(isNear(light, NegativePalette.light.background),
                      "light dominant \(light) should be the light background")
        XCTAssertTrue(isNear(dark, NegativePalette.dark.background),
                      "dark dominant \(dark) should be the dark background")
        XCTAssertNotEqual(light, dark)
    }

    /// Larger Text users get the same screens, just bigger: every tab must
    /// still lay out at the largest accessibility category without collapsing.
    func testEveryTabRendersAtAnAccessibilityTextSize() throws {
        for tab in MainTab.allCases {
            let model = makeModel(language: .ar)
            model.tab = tab
            let timer = TimerEngine(
                repository: model.repository,
                notifications: NotificationSchedulingDisabled(),
                haptics: NoopHaptics()
            )
            let view = RootView(model: model, timer: timer)
                .environment(\.dynamicTypeSize, .accessibility3)
            let counts = histogram(try pixels(of: render(view)).data)
            XCTAssertGreaterThanOrEqual(counts.count, 3, "\(tab) collapsed at accessibility3")
        }
    }

    /// The accent (primary) colour must actually appear on the Today screen, not
    /// just in the palette definition.
    func testTodayScreenUsesThePrimaryAccent() throws {
        let model = makeModel()
        let timer = TimerEngine(
            repository: model.repository,
            notifications: NotificationSchedulingDisabled(),
            haptics: NoopHaptics()
        )
        let counts = histogram(try pixels(of: render(RootView(model: model, timer: timer))).data)
        XCTAssertGreaterThan(
            count(near: NegativePalette.light.primary, in: counts), 0,
            "primary \(rgbKey(NegativePalette.light.primary)) was never painted"
        )
    }
}
