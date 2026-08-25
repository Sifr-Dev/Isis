import SwiftUI
import UIKit
import IsisDomain
import NegativeTheme

/// Settings: language, appearance, protocol start date, daily reminder alarms,
/// completion haptics, notification health and the medical/privacy notice.
public struct SettingsView: View {
    @ObservedObject var model: AppModel

    @Environment(\.palette) private var palette
    private var copy: AppStrings { model.copy }

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NegativeSpacing.xl) {
                Text(copy.settingsTitle)
                    .font(.negative(NegativeTypography.titleLarge))
                    .foregroundStyle(Color(palette.textPrimary))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("settings.title")

                languageAndThemeCard
                startDateCard
                remindersCard

                if model.notificationPermission == .denied {
                    notificationHint
                }

                privacyCard
            }
            .padding(NegativeSpacing.screen)
        }
    }

    // MARK: - Language & appearance

    private var languageAndThemeCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.xl) {
                Text(copy.languageAppearance)
                    .font(.negative(NegativeTypography.titleMedium))
                    .foregroundStyle(Color(palette.textPrimary))

                HStack(spacing: NegativeSpacing.m) {
                    ForEach(AppLanguage.allCases, id: \.self) { language in
                        Button {
                            model.setLanguage(language)
                        } label: {
                            Text(language.label)
                                .font(.negative(NegativeTypography.labelMedium))
                                .fontWeight(model.language == language ? .semibold : .regular)
                                .foregroundStyle(Color(model.language == language ? palette.primary : palette.textPrimary))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, NegativeSpacing.l)
                                .background(Color(model.language == language ? palette.primaryContainer : palette.surfaceSubtle))
                                .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                                        .strokeBorder(Color(model.language == language ? palette.primary : palette.outline), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(model.language == language ? [.isSelected] : [])
                        .accessibilityIdentifier("settings.language.\(language.rawValue)")
                    }
                }

                HStack(spacing: NegativeSpacing.m) {
                    ForEach(ThemeMode.allCases, id: \.self) { mode in
                        Button {
                            model.setThemeMode(mode)
                        } label: {
                            Text(themeLabel(mode))
                                .font(.negative(NegativeTypography.labelMedium))
                                .fontWeight(model.themeMode == mode ? .semibold : .regular)
                                .foregroundStyle(Color(model.themeMode == mode ? palette.primary : palette.textPrimary))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, NegativeSpacing.l)
                                .background(Color(model.themeMode == mode ? palette.primaryContainer : palette.surfaceSubtle))
                                .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                                        .strokeBorder(Color(model.themeMode == mode ? palette.primary : palette.outline), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(model.themeMode == mode ? [.isSelected] : [])
                        .accessibilityIdentifier("settings.theme.\(mode.rawValue)")
                    }
                }
            }
        }
    }

    private func themeLabel(_ mode: ThemeMode) -> String {
        switch mode {
        case .system: return copy.themeSystem
        case .light: return copy.themeLight
        case .dark: return copy.themeDark
        }
    }

    // MARK: - Start date

    private var startDateCard: some View {
        PanelCard {
            HStack(spacing: NegativeSpacing.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(copy.protocolStartDate)
                        .font(.negative(NegativeTypography.titleMedium))
                        .foregroundStyle(Color(palette.textPrimary))
                    Text("\(model.startDate.isoString) • \(copy.protocolDay(max(model.protocolDay, 1)))")
                        .font(.negative(NegativeTypography.bodySmall))
                        .monospacedDigit()
                        .foregroundStyle(Color(palette.textSecondary))
                        .accessibilityIdentifier("settings.startDateSummary")
                }
                Spacer(minLength: 0)
                DatePicker(
                    "",
                    selection: Binding(
                        get: { model.startDate.isoDate() ?? Date() },
                        set: { model.setStartDate(LocalDate.from($0, in: .current)) }
                    ),
                    displayedComponents: .date
                )
                .labelsHidden()
                .datePickerStyle(.compact)
                .tint(Color(palette.primary))
                .accessibilityLabel(copy.change)
                .accessibilityIdentifier("settings.startDatePicker")
            }
        }
    }

    // MARK: - Reminders

    private var remindersCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.xxl) {
                HStack {
                    Text(copy.dailyReminders)
                        .font(.negative(NegativeTypography.titleMedium))
                        .foregroundStyle(Color(palette.textPrimary))
                    Spacer()
                    Button {
                        Task { await model.sendTestNotification() }
                    } label: {
                        HStack(spacing: NegativeSpacing.xs) {
                            Image(systemName: "bell").font(.system(size: 13))
                            Text(copy.testNotification).font(.negative(NegativeTypography.labelMedium))
                        }
                        .foregroundStyle(Color(palette.textPrimary))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.testNotification")
                }

                ForEach(model.reminders, id: \.slot) { reminder in
                    reminderRow(reminder)
                }

                Toggle(isOn: Binding(
                    get: { model.vibrationEnabled },
                    set: { model.setVibrationEnabled($0) }
                )) {
                    Text(copy.vibrateOnCompletion)
                        .font(.negative(NegativeTypography.bodyMedium))
                        .foregroundStyle(Color(palette.textPrimary))
                }
                .tint(Color(palette.primary))
                .accessibilityIdentifier("settings.vibration")
            }
        }
    }

    private func reminderRow(_ reminder: ReminderConfig) -> some View {
        HStack(spacing: NegativeSpacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.slot.title(copy.language))
                    .font(.negative(NegativeTypography.bodyMedium))
                    .fontWeight(.medium)
                    .foregroundStyle(Color(palette.textPrimary))
                Text(reminder.timeLabel)
                    .font(.negative(NegativeTypography.labelMedium))
                    .monospacedDigit()
                    .foregroundStyle(Color(palette.primary))
            }

            Spacer(minLength: 0)

            DatePicker(
                "",
                selection: Binding(
                    get: { timeAsDate(hour: reminder.hour, minute: reminder.minute) },
                    set: { newValue in
                        let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        model.saveReminder(
                            ReminderConfig(
                                slot: reminder.slot,
                                hour: components.hour ?? reminder.hour,
                                minute: components.minute ?? reminder.minute,
                                enabled: reminder.enabled
                            )
                        )
                    }
                ),
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()
            .datePickerStyle(.compact)
            .tint(Color(palette.primary))
            .accessibilityLabel("\(reminder.slot.title(copy.language)) \(copy.time)")
            .accessibilityIdentifier("settings.time.\(reminder.slot.rawValue)")

            Toggle(isOn: Binding(
                get: { reminder.enabled },
                set: { enabled in
                    model.saveReminder(
                        ReminderConfig(
                            slot: reminder.slot,
                            hour: reminder.hour,
                            minute: reminder.minute,
                            enabled: enabled
                        )
                    )
                }
            )) {
                EmptyView()
            }
            .labelsHidden()
            .tint(Color(palette.primary))
            .accessibilityLabel("\(reminder.slot.title(copy.language)) \(copy.dailyReminders)")
            .accessibilityIdentifier("settings.enabled.\(reminder.slot.rawValue)")
        }
        .padding(.horizontal, NegativeSpacing.xl)
        .padding(.vertical, NegativeSpacing.m)
        .overlay(
            RoundedRectangle(cornerRadius: NegativeRadius.button, style: .continuous)
                .strokeBorder(Color(palette.outline), lineWidth: 1)
        )
    }

    private func timeAsDate(hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents(
            [.year, .month, .day],
            from: model.environment.now()
        )
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? model.environment.now()
    }

    // MARK: - Notification hint

    private var notificationHint: some View {
        VStack(alignment: .leading, spacing: NegativeSpacing.m) {
            Text(copy.notificationsDisabledHint)
                .font(.negative(NegativeTypography.bodySmall))
                .foregroundStyle(Color(palette.danger))
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text(copy.openSystemSettings)
                    .font(.negative(NegativeTypography.labelMedium))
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
            .accessibilityIdentifier("settings.openSystemSettings")
        }
        .padding(NegativeSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(palette.dangerContainer))
        .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous)
                .strokeBorder(Color(palette.danger), lineWidth: 1)
        )
        .accessibilityIdentifier("settings.notificationsDisabled")
    }

    // MARK: - Privacy

    private var privacyCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.m) {
                Text(copy.settingsPrivacyTitle)
                    .font(.negative(NegativeTypography.titleMedium))
                    .foregroundStyle(Color(palette.textPrimary))
                Text(copy.settingsPrivacyBody)
                    .font(.negative(NegativeTypography.bodySmall))
                    .foregroundStyle(Color(palette.textSecondary))
                Button {
                    model.reopenDisclaimer()
                } label: {
                    Text(copy.settingsPrivacyOpen)
                        .font(.negative(NegativeTypography.labelMedium))
                        .foregroundStyle(Color(palette.primary))
                }
                .buttonStyle(.plain)
                .padding(.top, NegativeSpacing.xxs)
                .accessibilityIdentifier("settings.privacyOpen")
            }
        }
    }
}
