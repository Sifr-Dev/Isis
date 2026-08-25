import SwiftUI
import IsisDomain
import NegativeTheme

/// The dedicated timers screen: live countdown, the three clinical presets and a
/// custom duration slider.
public struct TimersView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var timer: TimerEngine

    @Environment(\.palette) private var palette
    @State private var customMinutes = 30

    private var copy: AppStrings { model.copy }

    private struct Preset: Identifiable {
        let id: String
        let minutes: Int
        let labelEn: String
        let labelAr: String

        func label(_ language: AppLanguage) -> String {
            language == .ar ? labelAr : labelEn
        }
    }

    private let presets: [Preset] = [
        Preset(
            id: "performa_dry",
            minutes: 45,
            labelEn: "Performa → Gapzy Dry Window",
            labelAr: "جفاف بيرفورما قبل جابزي"
        ),
        Preset(
            id: "gapzy_absorb",
            minutes: 25,
            labelEn: "Gapzy Scalp Absorption",
            labelAr: "امتصاص لوشن جابزي"
        ),
        Preset(
            id: "marvel_pillow",
            minutes: 25,
            labelEn: "Marvel → Pillow-Safe Window",
            labelAr: "جفاف كريم مارفل قبل الوسادة"
        )
    ]

    public init(model: AppModel, timer: TimerEngine) {
        self.model = model
        self.timer = timer
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NegativeSpacing.xl) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(copy.timersTitle)
                        .font(.negative(NegativeTypography.titleLarge))
                        .foregroundStyle(Color(palette.textPrimary))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("timers.title")
                    Text(copy.timersSubtitle)
                        .font(.negative(NegativeTypography.bodySmall))
                        .foregroundStyle(Color(palette.textSecondary))
                }

                countdownCard

                ForEach(presets) { preset in
                    PanelCard {
                        HStack(spacing: NegativeSpacing.m) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(preset.label(copy.language))
                                    .font(.negative(NegativeTypography.titleMedium))
                                    .foregroundStyle(Color(palette.textPrimary))
                                Text(copy.minutesLabel(preset.minutes))
                                    .font(.negative(NegativeTypography.bodySmall))
                                    .foregroundStyle(Color(palette.textSecondary))
                            }
                            Spacer(minLength: 0)
                            PrimaryButton(copy.start) {
                                timer.start(
                                    id: preset.id,
                                    labelEn: preset.labelEn,
                                    labelAr: preset.labelAr,
                                    durationMinutes: preset.minutes
                                )
                            }
                            .frame(width: 96)
                            .accessibilityIdentifier("timers.preset.\(preset.id)")
                        }
                    }
                }

                customCard
            }
            .padding(NegativeSpacing.screen)
        }
    }

    // MARK: - Live card

    private var countdownCard: some View {
        PanelCard {
            VStack(spacing: NegativeSpacing.m) {
                Text(timer.state?.displayLabel(copy.language) ?? copy.noActiveCountdown)
                    .font(.negative(NegativeTypography.labelMedium))
                    .foregroundStyle(Color(palette.textSecondary))

                Text(TimerMath.formatSeconds(timer.state?.remainingSeconds ?? 0))
                    .font(.negative(NegativeTypography.countdownLarge, monospaced: true))
                    .monospacedDigit()
                    .foregroundStyle(
                        Color(timer.state?.isCompleted == true ? palette.primary : palette.textPrimary)
                    )
                    .accessibilityIdentifier("timers.countdown")

                if let state = timer.state {
                    HStack(spacing: NegativeSpacing.m) {
                        if !state.isCompleted {
                            PrimaryButton(state.isRunning ? copy.pause : copy.resume) {
                                timer.pauseResume()
                            }
                            .frame(maxWidth: 130)
                            .accessibilityIdentifier("timers.pauseResume")

                            SecondaryButton("+1m") {
                                timer.addMinute()
                            }
                            .accessibilityIdentifier("timers.addMinute")
                        }
                        SecondaryButton(copy.stop) {
                            timer.stop()
                        }
                        .accessibilityIdentifier("timers.stop")
                    }
                    .padding(.top, NegativeSpacing.xs)

                    IsisProgressBar(
                        progress: TimerMath.progress(
                            totalSeconds: state.totalSeconds,
                            remainingSeconds: state.remainingSeconds
                        ),
                        height: 3,
                        label: copy.cdTimerProgress
                    )
                }
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("timers.card")
    }

    // MARK: - Custom timer

    private var customCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.l) {
                HStack {
                    Text(copy.customCountdown)
                        .font(.negative(NegativeTypography.titleMedium))
                        .foregroundStyle(Color(palette.textPrimary))
                    Spacer()
                    Text(copy.customMinutes(customMinutes))
                        .font(.negative(NegativeTypography.labelMedium))
                        .monospacedDigit()
                        .foregroundStyle(Color(palette.primary))
                        .accessibilityIdentifier("timers.customValue")
                }

                Slider(
                    value: Binding(
                        get: { Double(customMinutes) },
                        set: { customMinutes = Int($0.rounded()) }
                    ),
                    in: 5...90,
                    step: 5
                )
                .tint(Color(palette.primary))
                .accessibilityLabel(copy.customCountdown)
                .accessibilityValue(copy.customMinutes(customMinutes))
                .accessibilityIdentifier("timers.customSlider")

                PrimaryButton(copy.startCustomTimer(customMinutes)) {
                    timer.start(
                        id: "custom_\(customMinutes)",
                        labelEn: copy.customWaitLabel(customMinutes),
                        labelAr: copy.customWaitLabel(customMinutes),
                        durationMinutes: customMinutes
                    )
                }
                .accessibilityIdentifier("timers.customStart")
            }
        }
    }
}
