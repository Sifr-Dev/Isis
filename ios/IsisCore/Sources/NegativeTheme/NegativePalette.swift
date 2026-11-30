import Foundation

/// How the app chooses between the light and dark palette.
///
/// Mirrors the Android `ThemePreference` and the values persisted by
/// `RegimenRepository`, so the mapping stays a one-line raw-value conversion.
public enum ThemeMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    /// System -> light -> dark -> system, matching the Android top-bar cycle.
    public var next: ThemeMode {
        switch self {
        case .system: return .light
        case .light: return .dark
        case .dark: return .system
        }
    }
}

/// The complete set of semantic colours the app may reference.
///
/// No view uses raw hex values: everything goes through this type, which is why
/// the theme can be tested and swapped without touching feature code.
public struct NegativePalette: Equatable, Sendable {
    public var background: RGBA
    public var surface: RGBA
    public var surfaceSubtle: RGBA
    public var outline: RGBA
    public var textPrimary: RGBA
    public var textSecondary: RGBA
    public var primary: RGBA
    public var onPrimary: RGBA
    public var primaryContainer: RGBA
    public var amber: RGBA
    public var amberContainer: RGBA
    public var danger: RGBA
    public var dangerContainer: RGBA

    public init(
        background: RGBA,
        surface: RGBA,
        surfaceSubtle: RGBA,
        outline: RGBA,
        textPrimary: RGBA,
        textSecondary: RGBA,
        primary: RGBA,
        onPrimary: RGBA,
        primaryContainer: RGBA,
        amber: RGBA,
        amberContainer: RGBA,
        danger: RGBA,
        dangerContainer: RGBA
    ) {
        self.background = background
        self.surface = surface
        self.surfaceSubtle = surfaceSubtle
        self.outline = outline
        self.textPrimary = textPrimary
        self.textSecondary = textSecondary
        self.primary = primary
        self.onPrimary = onPrimary
        self.primaryContainer = primaryContainer
        self.amber = amber
        self.amberContainer = amberContainer
        self.danger = danger
        self.dangerContainer = dangerContainer
    }

    /// Pairs that carry text and must stay readable. Kept here (not in tests) so
    /// both the CI contrast test and any future design lint share one source.
    public var textPairs: [(foreground: RGBA, background: RGBA, isLargeText: Bool)] {
        [
            (textPrimary, background, false),
            (textPrimary, surface, false),
            (textSecondary, background, false),
            (textSecondary, surface, false),
            (textSecondary, surfaceSubtle, false),
            (primary, background, false),
            (primary, surface, false),
            (danger, background, false),
            (danger, dangerContainer, false),
            (amber, background, false),
            (onPrimary, primary, false)
        ]
    }
}

public extension NegativePalette {
    /// Ported 1:1 from the Android `IsisPalette` light tokens.
    static let light = NegativePalette(
        background: RGBA(hex: 0xF7F7F5),
        surface: RGBA(hex: 0xFFFFFF),
        surfaceSubtle: RGBA(hex: 0xEFECE6),
        outline: RGBA(hex: 0xDFDDD6),
        textPrimary: RGBA(hex: 0x161615),
        textSecondary: RGBA(hex: 0x5D5C57),
        primary: RGBA(hex: 0x1E5B41),
        onPrimary: RGBA(hex: 0xFFFFFF),
        primaryContainer: RGBA(hex: 0xE4EFEA),
        amber: RGBA(hex: 0x8F5412),
        amberContainer: RGBA(hex: 0xF7EFE4),
        danger: RGBA(hex: 0x962B2B),
        dangerContainer: RGBA(hex: 0xF9EAEA)
    )

    /// Ported 1:1 from the Android `IsisPalette` dark tokens.
    static let dark = NegativePalette(
        background: RGBA(hex: 0x111110),
        surface: RGBA(hex: 0x191918),
        surfaceSubtle: RGBA(hex: 0x222220),
        outline: RGBA(hex: 0x2D2D2A),
        textPrimary: RGBA(hex: 0xECECE8),
        textSecondary: RGBA(hex: 0x96958E),
        primary: RGBA(hex: 0x56A884),
        onPrimary: RGBA(hex: 0x0B1F16),
        primaryContainer: RGBA(hex: 0x192E24),
        amber: RGBA(hex: 0xD69E4E),
        amberContainer: RGBA(hex: 0x2A2115),
        danger: RGBA(hex: 0xD96E6E),
        dangerContainer: RGBA(hex: 0x2B1818)
    )

    /// Resolves the persisted preference plus the live system appearance.
    static func resolve(mode: ThemeMode, systemDark: Bool) -> NegativePalette {
        switch mode {
        case .light: return .light
        case .dark: return .dark
        case .system: return systemDark ? .dark : .light
        }
    }
}
