import Foundation

/// The restrained type scale shared by every Isis/Negative surface.
///
/// Sizes and line heights mirror the Android `RestrainedTypography` object so
/// the two apps read identically at a glance.
public struct NegativeTypeStyle: Equatable, Sendable {
    public let size: Double
    public let lineHeight: Double
    public let weight: NegativeFontWeight

    public init(size: Double, lineHeight: Double, weight: NegativeFontWeight) {
        self.size = size
        self.lineHeight = lineHeight
        self.weight = weight
    }
}

public enum NegativeFontWeight: String, Sendable {
    case regular
    case medium
    case semibold
}

public enum NegativeTypography {
    public static let titleLarge = NegativeTypeStyle(size: 20, lineHeight: 26, weight: .semibold)
    public static let titleMedium = NegativeTypeStyle(size: 15, lineHeight: 20, weight: .semibold)
    public static let bodyMedium = NegativeTypeStyle(size: 13.5, lineHeight: 19, weight: .regular)
    public static let bodySmall = NegativeTypeStyle(size: 12, lineHeight: 17, weight: .regular)
    public static let labelMedium = NegativeTypeStyle(size: 11.5, lineHeight: 15, weight: .medium)
    public static let labelSmall = NegativeTypeStyle(size: 10.5, lineHeight: 14, weight: .medium)

    /// The monospaced countdown face. Tabular numerals keep the seconds from
    /// shifting the layout on every tick.
    public static let countdownLarge = NegativeTypeStyle(size: 42, lineHeight: 48, weight: .semibold)
    public static let countdownInline = NegativeTypeStyle(size: 20, lineHeight: 26, weight: .semibold)

    public static let all: [(name: String, style: NegativeTypeStyle)] = [
        ("titleLarge", titleLarge),
        ("titleMedium", titleMedium),
        ("bodyMedium", bodyMedium),
        ("bodySmall", bodySmall),
        ("labelMedium", labelMedium),
        ("labelSmall", labelSmall),
        ("countdownLarge", countdownLarge),
        ("countdownInline", countdownInline)
    ]
}

/// Spacing and corner-radius steps. Views compose these instead of hard-coding
/// numbers, matching the Android `dp` usage.
public enum NegativeSpacing {
    public static let xxs: Double = 2
    public static let xs: Double = 4
    public static let s: Double = 6
    public static let m: Double = 8
    public static let l: Double = 10
    public static let xl: Double = 12
    public static let xxl: Double = 14
    public static let screen: Double = 16
    public static let section: Double = 20
    public static let page: Double = 24
}

public enum NegativeRadius {
    public static let tag: Double = 5
    public static let control: Double = 6
    public static let button: Double = 8
    public static let card: Double = 10
    public static let sheet: Double = 16
}
