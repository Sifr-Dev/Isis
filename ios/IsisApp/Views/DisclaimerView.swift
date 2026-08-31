import SwiftUI
import IsisTheme

/// First-run medical and privacy notice, reopened from Settings.
///
/// Deliberately blocks the rest of the app until accepted: the Android build
/// does the same because the notice is the app's medical disclaimer.
public struct DisclaimerView: View {
    let copy: AppStrings
    let onToggleLanguage: () -> Void
    let onAccept: () -> Void

    @Environment(\.palette) private var palette

    public init(copy: AppStrings, onToggleLanguage: @escaping () -> Void, onAccept: @escaping () -> Void) {
        self.copy = copy
        self.onToggleLanguage = onToggleLanguage
        self.onAccept = onAccept
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: IsisSpacing.screen) {
                HStack {
                    Text(copy.appName)
                        .isisFont(IsisTypography.titleLarge)
                        .foregroundStyle(Color(palette.textPrimary))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button(action: onToggleLanguage) {
                        Text(copy.languageSwapLabel)
                            .isisFont(IsisTypography.labelMedium)
                            .foregroundStyle(Color(palette.textPrimary))
                            .padding(.horizontal, IsisSpacing.l)
                            .padding(.vertical, IsisSpacing.s)
                            .background(Color(palette.surfaceSubtle))
                            .clipShape(RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous)
                                    .strokeBorder(Color(palette.outline), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(copy.cdChangeLanguage)
                    .accessibilityIdentifier("disclaimer.language")
                }

                Text(copy.disclaimerTitle)
                    .isisFont(IsisTypography.titleLarge)
                    .foregroundStyle(Color(palette.textPrimary))
                    .accessibilityIdentifier("disclaimer.title")

                Text(copy.disclaimerIntro)
                    .isisFont(IsisTypography.bodyMedium)
                    .foregroundStyle(Color(palette.textSecondary))

                Text(copy.disclaimerNotAdvice)
                    .isisFont(IsisTypography.bodySmall)
                    .foregroundStyle(Color(palette.danger))
                    .padding(IsisSpacing.xxl)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(palette.dangerContainer))
                    .clipShape(RoundedRectangle(cornerRadius: IsisRadius.card, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: IsisRadius.card, style: .continuous)
                            .strokeBorder(Color(palette.danger), lineWidth: 1)
                    )

                Text(copy.disclaimerEmergency)
                    .isisFont(IsisTypography.bodySmall)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(palette.textPrimary))

                VStack(alignment: .leading, spacing: IsisSpacing.s) {
                    Text(copy.disclaimerPrivacyTitle)
                        .isisFont(IsisTypography.titleMedium)
                        .foregroundStyle(Color(palette.textPrimary))
                    Text(copy.disclaimerPrivacy)
                        .isisFont(IsisTypography.bodySmall)
                        .foregroundStyle(Color(palette.textSecondary))
                    Text(copy.disclaimerNetwork)
                        .isisFont(IsisTypography.bodySmall)
                        .foregroundStyle(Color(palette.textSecondary))
                }
                .padding(IsisSpacing.xxl)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(palette.surface))
                .clipShape(RoundedRectangle(cornerRadius: IsisRadius.card, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: IsisRadius.card, style: .continuous)
                        .strokeBorder(Color(palette.outline), lineWidth: 1)
                )

                PrimaryButton(copy.disclaimerAccept, icon: "checkmark") {
                    onAccept()
                }
                .accessibilityIdentifier("disclaimer.accept")

                Text(copy.disclaimerFooter)
                    .isisFont(IsisTypography.labelSmall)
                    .foregroundStyle(Color(palette.textSecondary))
            }
            .padding(.horizontal, IsisSpacing.section)
            .padding(.vertical, IsisSpacing.page)
        }
        .background(Color(palette.background).ignoresSafeArea())
    }
}
