import SwiftUI
import UIKit
import IsisDomain
import IsisTheme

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
            VStack(alignment: .leading, spacing: IsisSpacing.xl) {
                Text(copy.settingsTitle)
                    .isisFont(IsisTypography.titleLarge)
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
            .padding(IsisSpacing.screen)
        }
    }

    // MARK: - Language & appearance

    private var languageAndThemeCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: IsisSpacing.xl) {
                Text(copy.languageAppearance)
                    .isisFont(IsisTypography.titleMedium)
                    .foregroundStyle(Color(palette.textPrimary))

                HStack(spacing: IsisSpacing.m) {
                    ForEach(AppLanguage.allCases, id: \.self) { language in
                        Button {
                            model.setLanguage(language)
                        } label: {
                            Text(language.label)
                                .isisFont(IsisTypography.labelMedium)
                                .fontWeight(model.language == language ? .semibold : .regular)
                                .foregroundStyle(Color(model.language == language ? palette.primary : palette.textPrimary))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, IsisSpacing.l)
                                .background(Color(model.language == language ? palette.primaryContainer : palette.surfaceSubtle))
                                .clipShape(RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous)
                                        .strokeBorder(Color(model.language == language ? palette.primary : palette.outline), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(model.language == language ? [.isSelected] : [])
                        .accessibilityIdentifier("settings.language.\(language.rawValue)")
                    }
                }

                HStack(spacing: IsisSpacing.m) {
                    ForEach(ThemeMode.allCases, id: \.self) { mode in
                        Button {
                            model.setThemeMode(mode)
                        } label: {
                            Text(themeLabel(mode))
                                .isisFont(IsisTypography.labelMedium)
                                .fontWeight(model.themeMode == mode ? .semibold : .regular)
                                .foregroundStyle(Color(model.themeMode == mode ? palette.primary : palette.textPrimary))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, IsisSpacing.l)
                                .background(Color(model.themeMode == mode ? palette.primaryContainer : palette.surfaceSubtle))
                                .clipShape(RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous)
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
            HStack(spacing: IsisSpacing.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(copy.protocolStartDate)
                        .isisFont(IsisTypography.titleMedium)
                        .foregroundStyle(Color(palette.textPrimary))
                    Text("\(model.startDate.isoString) • \(copy.protocolDay(max(model.protocolDay, 1)))")
                        .isisFont(IsisTypography.bodySmall)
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
            VStack(alignment: .leading, spacing: IsisSpacing.xxl) {
                HStack {
                    Text(copy.dailyReminders)
                        .isisFont(IsisTypography.titleMedium)
                        .foregroundStyle(Color(palette.textPrimary))
                    Spacer()
                    Button {
                        Task { await model.sendTestNotification() }
                    } label: {
                        HStack(spacing: IsisSpacing.xs) {
                            Image(systemName: "bell").font(.system(size: 13))
                            Text(copy.testNotification).isisFont(IsisTypography.labelMedium)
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
                        .isisFont(IsisTypography.bodyMedium)
                        .foregroundStyle(Color(palette.textPrimary))
                }
                .tint(Color(palette.primary))
                .accessibilityIdentifier("settings.vibration")
            }
        }
    }

    private func reminderRow(_ reminder: ReminderConfig) -> some View {
        HStack(spacing: IsisSpacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.slot.title(copy.language))
                    .isisFont(IsisTypography.bodyMedium)
                    .fontWeight(.medium)
                    .foregroundStyle(Color(palette.textPrimary))
                Text(reminder.timeLabel)
                    .isisFont(IsisTypography.labelMedium)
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
        .padding(.horizontal, IsisSpacing.xl)
        .padding(.vertical, IsisSpacing.m)
        .overlay(
            RoundedRectangle(cornerRadius: IsisRadius.button, style: .continuous)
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
        VStack(alignment: .leading, spacing: IsisSpacing.m) {
            Text(copy.notificationsDisabledHint)
                .isisFont(IsisTypography.bodySmall)
                .foregroundStyle(Color(palette.danger))
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text(copy.openSystemSettings)
                    .isisFont(IsisTypography.labelMedium)
                    .foregroundStyle(Color(palette.textPrimary))
                    .padding(.horizontal, IsisSpacing.xl)
                    .padding(.vertical, IsisSpacing.s)
                    .background(Color(palette.surface))
                    .clipShape(RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: IsisRadius.control, style: .continuous)
                            .strokeBorder(Color(palette.outline), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.openSystemSettings")
        }
        .padding(IsisSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(palette.dangerContainer))
        .clipShape(RoundedRectangle(cornerRadius: IsisRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: IsisRadius.card, style: .continuous)
                .strokeBorder(Color(palette.danger), lineWidth: 1)
        )
        .accessibilityIdentifier("settings.notificationsDisabled")
    }

    // MARK: - Privacy

    private var privacyCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: IsisSpacing.m) {
                Text(copy.settingsPrivacyTitle)
                    .isisFont(IsisTypography.titleMedium)
                    .foregroundStyle(Color(palette.textPrimary))
                Text(copy.settingsPrivacyBody)
                    .isisFont(IsisTypography.bodySmall)
                    .foregroundStyle(Color(palette.textSecondary))
                Button {
                    model.reopenDisclaimer()
                } label: {
                    Text(copy.settingsPrivacyOpen)
                        .isisFont(IsisTypography.labelMedium)
                        .foregroundStyle(Color(palette.primary))
                }
                .buttonStyle(.plain)
                .padding(.top, IsisSpacing.xxs)
                .accessibilityIdentifier("settings.privacyOpen")
            }
        }
    }
}
