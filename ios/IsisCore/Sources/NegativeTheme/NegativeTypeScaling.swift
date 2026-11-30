import Foundation

/// A platform-neutral mirror of the system text-size categories.
///
/// The app maps SwiftUI's `DynamicTypeSize` onto this enum, which keeps the
/// scaling rules in the testable theme module (and therefore checkable on Linux)
/// while the views stay free of duplicated magic numbers.
public enum NegativeDynamicType: String, CaseIterable, Sendable {
    case xSmall
    case small
    case medium
    case large
    case xLarge
    case xxLarge
    case xxxLarge
    case accessibility1
    case accessibility2
    case accessibility3
    case accessibility4
    case accessibility5

    public var isAccessibilitySize: Bool {
        switch self {
        case .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5:
            return true
        default:
            return false
        }
    }
}

public enum NegativeTypeScaling {
    /// Multipliers applied to every type token. `large` is the system default
    /// and maps to 1.0 so the ported Android sizes are preserved exactly at the
    /// default setting.
    public static func factor(for size: NegativeDynamicType) -> Double {
        switch size {
        case .xSmall: return 0.82
        case .small: return 0.88
        case .medium: return 0.94
        case .large: return 1.0
        case .xLarge: return 1.12
        case .xxLarge: return 1.23
        case .xxxLarge: return 1.35
        case .accessibility1: return 1.6
        case .accessibility2: return 1.9
        case .accessibility3: return 2.2
        case .accessibility4: return 2.5
        case .accessibility5: return 2.9
        }
    }
}

public extension NegativeTypeStyle {
    /// Returns this style multiplied by a Dynamic Type factor, keeping the
    /// original size/line-height relationship so multi-line copy still breathes.
    func scaled(by factor: Double) -> NegativeTypeStyle {
        NegativeTypeStyle(
            size: size * factor,
            lineHeight: lineHeight * factor,
            weight: weight
        )
    }
}
