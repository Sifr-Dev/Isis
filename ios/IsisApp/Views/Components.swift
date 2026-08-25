import SwiftUI
import IsisDomain
import NegativeTheme

// MARK: - Theme bridge

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = NegativePalette.light
}

public extension EnvironmentValues {
    var palette: NegativePalette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

public extension Color {
    /// The single place where the framework-independent palette becomes a
    /// SwiftUI colour. Every view goes through this, never through literals.
    init(_ rgba: RGBA) {
        self.init(
            .sRGB,
            red: rgba.red,
            green: rgba.green,
            blue: rgba.blue,
            opacity: rgba.alpha
        )
    }
}

public extension Font {
    static func negative(_ style: NegativeTypeStyle, monospaced: Bool = false) -> Font {
        .system(
            size: style.size,
            weight: style.weight.swiftUI,
            design: monospaced ? .monospaced : .default
        )
    }
}

extension DynamicTypeSize {
    /// Bridges the SwiftUI category to the platform-neutral theme enum.
    var negative: NegativeDynamicType {
        switch self {
        case .xSmall: return .xSmall
        case .small: return .small
        case .medium: return .medium
        case .large: return .large
        case .xLarge: return .xLarge
        case .xxLarge: return .xxLarge
        case .xxxLarge: return .xxxLarge
        case .accessibility1: return .accessibility1
        case .accessibility2: return .accessibility2
        case .accessibility3: return .accessibility3
        case .accessibility4: return .accessibility4
        case .accessibility5: return .accessibility5
        @unknown default: return .large
        }
    }
}

/// Applies a Negative type token scaled by the user's Dynamic Type setting.
public struct NegativeFontModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let style: NegativeTypeStyle
    private let monospaced: Bool

    public init(style: NegativeTypeStyle, monospaced: Bool) {
        self.style = style
        self.monospaced = monospaced
    }

    public func body(content: Content) -> some View {
        let scaled = style.scaled(by: NegativeTypeScaling.factor(for: dynamicTypeSize.negative))
        return content.font(
            .system(
                size: scaled.size,
                weight: style.weight.swiftUI,
                design: monospaced ? .monospaced : .default
            )
        )
    }
}

public extension View {
    /// Preferred over `.negativeFont(...)` in screens: it reads the Dynamic
    /// Type environment, so text grows for Larger Text users.
    func negativeFont(_ style: NegativeTypeStyle, monospaced: Bool = false) -> some View {
        modifier(NegativeFontModifier(style: style, monospaced: monospaced))
    }
}

extension NegativeFontWeight {
    var swiftUI: Font.Weight {
        switch self {
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        }
    }
}

// MARK: - Surfaces

/// The standard bordered panel used by every screen, matching the Android
/// `Surface(shape = RoundedCornerShape(10.dp), border = ...)` cards.
public struct PanelCard<Content: View>: View {
    @Environment(\.palette) private var palette
    private let background: Color?
    private let border: Color?
    private let content: Content

    public init(
        background: Color? = nil,
        border: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.border = border
        self.content = content()
    }

    public var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NegativeSpacing.xxl)
            .background(background ?? Color(palette.surface))
            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous)
                    .strokeBorder(border ?? Color(palette.outline), lineWidth: 1)
            )
    }
}

public struct PillTag: View {
    @Environment(\.palette) private var palette
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .negativeFont(NegativeTypography.labelSmall)
            .foregroundStyle(Color(palette.textSecondary))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Color(palette.surfaceSubtle))
            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.tag, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: NegativeRadius.tag, style: .continuous)
                    .strokeBorder(Color(palette.outline), lineWidth: 1)
            )
    }
}

public struct SectionHeader: View {
    @Environment(\.palette) private var palette
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        Text(title)
            .negativeFont(NegativeTypography.labelMedium)
            .foregroundStyle(Color(palette.textSecondary))
            .textCase(.uppercase)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Thin progress bar. Exposed as a single accessibility element with a
/// percentage value, mirroring the Android `LinearProgressIndicator` semantics.
public struct IsisProgressBar: View {
    @Environment(\.palette) private var palette
    private let progress: Double
    private let height: CGFloat
    private let label: String?

    public init(progress: Double, height: CGFloat = 5, label: String? = nil) {
        self.progress = min(max(progress, 0), 1)
        self.height = height
        self.label = label
    }

    public var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(palette.surfaceSubtle))
                Capsule()
                    .fill(Color(palette.primary))
                    .frame(width: max(0, geometry.size.width * progress))
            }
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label ?? ""))
        .accessibilityValue(Text("\(Int((progress * 100).rounded()))%"))
    }
}

// MARK: - Chips

/// Selectable chip used for target zones, reminder slots, quick searches and
/// language/theme pickers.
public struct ChoiceChip: View {
    @Environment(\.palette) private var palette
    private let label: String
    private let isSelected: Bool
    private let action: () -> Void

    public init(_ label: String, isSelected: Bool, action: @escaping () -> Void) {
        self.label = label
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(label)
                .negativeFont(NegativeTypography.labelSmall)
                .foregroundStyle(Color(isSelected ? palette.primary : palette.textPrimary))
                .padding(.horizontal, NegativeSpacing.l)
                .padding(.vertical, NegativeSpacing.s)
                .background(Color(isSelected ? palette.primaryContainer : palette.surfaceSubtle))
                .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                        .strokeBorder(Color(isSelected ? palette.primary : palette.outline), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - Buttons

public struct PrimaryButton: View {
    @Environment(\.palette) private var palette
    private let title: String
    private let icon: String?
    private let action: () -> Void

    public init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: NegativeSpacing.s) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 15, weight: .semibold))
                }
                Text(title).negativeFont(NegativeTypography.labelMedium)
            }
            .foregroundStyle(Color(palette.onPrimary))
            .frame(maxWidth: .infinity)
            .padding(.vertical, NegativeSpacing.l)
            .background(Color(palette.primary))
            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.button, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

public struct SecondaryButton: View {
    @Environment(\.palette) private var palette
    private let title: String
    private let icon: String?
    private let action: () -> Void

    public init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: NegativeSpacing.xs) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 14, weight: .medium))
                }
                Text(title).negativeFont(NegativeTypography.labelMedium)
            }
            .foregroundStyle(Color(palette.textPrimary))
            .padding(.horizontal, NegativeSpacing.xl)
            .padding(.vertical, NegativeSpacing.s)
            .background(Color(palette.surface))
            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                    .strokeBorder(Color(palette.outline), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

/// A compact icon button that keeps a 44 pt hit target even when the glyph is
/// small, which is the Apple accessibility minimum.
public struct IconTap: View {
    @Environment(\.palette) private var palette
    private let systemName: String
    private let label: String
    private let tint: Color?
    private let action: () -> Void

    public init(_ systemName: String, label: String, tint: Color? = nil, action: @escaping () -> Void) {
        self.systemName = systemName
        self.label = label
        self.tint = tint
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(tint ?? Color(palette.textSecondary))
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(minWidth: 44, minHeight: 44)
        .accessibilityLabel(label)
    }
}

// MARK: - Form building blocks

public struct FieldLabel: View {
    @Environment(\.palette) private var palette
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .negativeFont(NegativeTypography.labelMedium)
            .foregroundStyle(Color(palette.textSecondary))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public struct IsisTextField: View {
    @Environment(\.palette) private var palette
    private let placeholder: String
    @Binding private var text: String
    private var axis: Axis = .horizontal

    public init(_ placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        self._text = text
    }

    public func multiline() -> IsisTextField {
        var copy = self
        copy.axis = .vertical
        return copy
    }

    public var body: some View {
        TextField(placeholder, text: $text, axis: axis)
            .negativeFont(NegativeTypography.bodySmall)
            .foregroundStyle(Color(palette.textPrimary))
            .padding(.horizontal, NegativeSpacing.l)
            .padding(.vertical, NegativeSpacing.m)
            .background(Color(palette.surface))
            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                    .strokeBorder(Color(palette.outline), lineWidth: 1)
            )
            .lineLimit(axis == .vertical ? 3...6 : 1...1)
    }
}

public struct ErrorBanner: View {
    @Environment(\.palette) private var palette
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .negativeFont(NegativeTypography.bodySmall)
            .foregroundStyle(Color(palette.danger))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NegativeSpacing.xl)
            .background(Color(palette.dangerContainer))
            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.button, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: NegativeRadius.button, style: .continuous)
                    .strokeBorder(Color(palette.danger), lineWidth: 1)
            )
            .accessibilityAddTraits(.isStaticText)
    }
}
