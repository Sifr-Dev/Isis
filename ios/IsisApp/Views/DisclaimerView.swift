import SwiftUI
import NegativeTheme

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
            VStack(alignment: .leading, spacing: NegativeSpacing.screen) {
                HStack {
                    Text(copy.appName)
                        .negativeFont(NegativeTypography.titleLarge)
                        .foregroundStyle(Color(palette.textPrimary))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button(action: onToggleLanguage) {
                        Text(copy.languageSwapLabel)
                            .negativeFont(NegativeTypography.labelMedium)
                            .foregroundStyle(Color(palette.textPrimary))
                            .padding(.horizontal, NegativeSpacing.l)
                            .padding(.vertical, NegativeSpacing.s)
                            .background(Color(palette.surfaceSubtle))
                            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                                    .strokeBorder(Color(palette.outline), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(copy.cdChangeLanguage)
                    .accessibilityIdentifier("disclaimer.language")
                }

                Text(copy.disclaimerTitle)
                    .negativeFont(NegativeTypography.titleLarge)
                    .foregroundStyle(Color(palette.textPrimary))
                    .accessibilityIdentifier("disclaimer.title")

                Text(copy.disclaimerIntro)
                    .negativeFont(NegativeTypography.bodyMedium)
                    .foregroundStyle(Color(palette.textSecondary))

                Text(copy.disclaimerNotAdvice)
                    .negativeFont(NegativeTypography.bodySmall)
                    .foregroundStyle(Color(palette.danger))
                    .padding(NegativeSpacing.xxl)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(palette.dangerContainer))
                    .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous)
                            .strokeBorder(Color(palette.danger), lineWidth: 1)
                    )

                Text(copy.disclaimerEmergency)
                    .negativeFont(NegativeTypography.bodySmall)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(palette.textPrimary))

                VStack(alignment: .leading, spacing: NegativeSpacing.s) {
                    Text(copy.disclaimerPrivacyTitle)
                        .negativeFont(NegativeTypography.titleMedium)
                        .foregroundStyle(Color(palette.textPrimary))
                    Text(copy.disclaimerPrivacy)
                        .negativeFont(NegativeTypography.bodySmall)
                        .foregroundStyle(Color(palette.textSecondary))
                    Text(copy.disclaimerNetwork)
                        .negativeFont(NegativeTypography.bodySmall)
                        .foregroundStyle(Color(palette.textSecondary))
                }
                .padding(NegativeSpacing.xxl)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(palette.surface))
                .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous)
                        .strokeBorder(Color(palette.outline), lineWidth: 1)
                )

                PrimaryButton(copy.disclaimerAccept, icon: "checkmark") {
                    onAccept()
                }
                .accessibilityIdentifier("disclaimer.accept")

                Text(copy.disclaimerFooter)
                    .negativeFont(NegativeTypography.labelSmall)
                    .foregroundStyle(Color(palette.textSecondary))
            }
            .padding(.horizontal, NegativeSpacing.section)
            .padding(.vertical, NegativeSpacing.page)
        }
        .background(Color(palette.background).ignoresSafeArea())
    }
}
