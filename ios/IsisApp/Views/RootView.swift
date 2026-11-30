import SwiftUI
import IsisDomain
import NegativeTheme

/// The root of the app: the first-run gate, the shell, the modal sheets and the
/// scene-phase lifecycle wiring.
public struct RootView: View {
    @ObservedObject private var model: AppModel
    @ObservedObject private var timer: TimerEngine

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase

    /// `ImageRenderer` snapshots run without a window scene, so tests pin the
    /// appearance explicitly; the running app passes nil and follows the scene.
    private let colorSchemeOverride: ColorScheme?

    public init(model: AppModel, timer: TimerEngine, colorSchemeOverride: ColorScheme? = nil) {
        self.model = model
        self.timer = timer
        self.colorSchemeOverride = colorSchemeOverride
    }

    private var copy: AppStrings { model.copy }
    private var effectiveScheme: ColorScheme { colorSchemeOverride ?? colorScheme }
    private var palette: NegativePalette {
        NegativePalette.resolve(mode: model.themeMode, systemDark: effectiveScheme == .dark)
    }
    private var preferredScheme: ColorScheme? {
        if let colorSchemeOverride { return colorSchemeOverride }
        switch model.themeMode {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    public var body: some View {
        Group {
            if model.disclaimerAccepted {
                shell
            } else {
                DisclaimerView(
                    copy: copy,
                    onToggleLanguage: { model.toggleLanguage() },
                    onAccept: { model.acceptDisclaimer() }
                )
            }
        }
        .environment(\.palette, palette)
        .environment(\.layoutDirection, model.isRightToLeft ? .rightToLeft : .leftToRight)
        .preferredColorScheme(preferredScheme)
        .tint(Color(palette.primary))
        .task {
            timer.updateCopy(copy)
            timer.syncFromStorage()
            await model.start()
        }
        .onChange(of: model.language) { _, _ in
            timer.updateCopy(copy)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                timer.handleWillEnterForeground()
                model.handleScenePhaseActive()
            case .background:
                timer.handleDidEnterBackground()
            case .inactive:
                break
            @unknown default:
                break
            }
        }
        .sheet(item: Binding(
            get: { sheetRoute },
            set: { route in
                guard let route else { return }
                switch route {
                case .journal:
                    model.dismissJournal()
                case .add:
                    model.dismissAddSheet()
                }
            }
        )) { route in
            switch route {
            case .journal(let payload):
                JournalSheet(
                    payload: payload,
                    initialLanguage: model.language,
                    copy: copy,
                    onAddToRegimen: { model.addFromJournal() },
                    onDismiss: { model.dismissJournal() }
                )
                .environment(\.palette, palette)
                .environment(\.layoutDirection, model.isRightToLeft ? .rightToLeft : .leftToRight)
            case .add(let draft):
                AddMedicationSheet(
                    draft: draft,
                    copy: copy,
                    onSave: { model.saveMedication($0) },
                    onDismiss: { model.dismissAddSheet() }
                )
                .environment(\.palette, palette)
                .environment(\.layoutDirection, model.isRightToLeft ? .rightToLeft : .leftToRight)
            }
        }
    }

    /// One presenter for both modal flows: SwiftUI only keeps a single active
    /// `.sheet` per view, so the two model-driven sheets are routed through one
    /// identifiable value.
    private enum SheetRoute: Identifiable {
        case journal(JournalPayload)
        case add(AddMedicationDraft)

        var id: String {
            switch self {
            case .journal(let payload): return "journal-\(payload.id.uuidString)"
            case .add(let draft): return "add-\(draft.id.uuidString)"
            }
        }
    }

    private var sheetRoute: SheetRoute? {
        if let journal = model.journal { return .journal(journal) }
        if let draft = model.addDraft { return .add(draft) }
        return nil
    }

    private var shell: some View {
        VStack(spacing: 0) {
            TopBar(model: model)
            if let timerState = timer.state {
                ActiveTimerBanner(
                    timer: timerState,
                    copy: copy,
                    onPauseResume: { timer.pauseResume() },
                    onAddMinute: { timer.addMinute() },
                    onStop: { timer.stop() }
                )
            }
            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            BottomNav(model: model)
        }
        .background(Color(palette.background).ignoresSafeArea())
    }

    @ViewBuilder
    private var tabContent: some View {
        switch model.tab {
        case .today:
            TodayView(model: model, timer: timer)
        case .timers:
            TimersView(model: model, timer: timer)
        case .medications:
            MedicationsView(model: model)
        case .settings:
            SettingsView(model: model)
        }
    }
}

// MARK: - Top bar

struct TopBar: View {
    @ObservedObject var model: AppModel
    @Environment(\.palette) private var palette
    private var copy: AppStrings { model.copy }

    var body: some View {
        HStack(spacing: NegativeSpacing.m) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(Color(palette.primary))
                .frame(width: 9, height: 9)
                .accessibilityHidden(true)

            Text(copy.appName)
                .font(.negative(NegativeTypography.titleLarge))
                .foregroundStyle(Color(palette.textPrimary))
                .accessibilityIdentifier("brand.name")

            Text(copy.protocolDay(max(model.protocolDay, 1)))
                .font(.negative(NegativeTypography.labelMedium))
                .monospacedDigit()
                .foregroundStyle(Color(palette.textSecondary))
                .padding(.horizontal, NegativeSpacing.m)
                .padding(.vertical, 3)
                .background(Color(palette.surfaceSubtle))
                .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                        .strokeBorder(Color(palette.outline), lineWidth: 1)
                )
                .accessibilityIdentifier("protocol.day")

            Spacer(minLength: 0)

            Button(action: { model.toggleLanguage() }) {
                HStack(spacing: 5) {
                    Image(systemName: "character.book.closed")
                        .font(.system(size: 13, weight: .medium))
                    Text(copy.languageSwapLabel)
                        .font(.negative(NegativeTypography.labelMedium))
                        .fontWeight(.semibold)
                }
                .foregroundStyle(Color(palette.textPrimary))
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color(palette.surfaceSubtle))
                .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                        .strokeBorder(Color(palette.outline), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(copy.cdChangeLanguage)
            .accessibilityIdentifier("toolbar.language")

            Button(action: { model.cycleTheme() }) {
                Image(systemName: model.themeMode == .dark ? "moon" : "sun.max")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color(palette.textSecondary))
                    .frame(width: 30, height: 30)
                    .background(Color(palette.surfaceSubtle))
                    .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                            .strokeBorder(Color(palette.outline), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(copy.cdChangeTheme)
            .accessibilityIdentifier("toolbar.theme")
        }
        .padding(.horizontal, NegativeSpacing.screen)
        .padding(.vertical, NegativeSpacing.l)
        .background(Color(palette.surface))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(palette.outline)).frame(height: 1)
        }
    }
}

// MARK: - Bottom navigation

struct BottomNav: View {
    @ObservedObject var model: AppModel
    @Environment(\.palette) private var palette
    private var copy: AppStrings { model.copy }

    private var items: [(tab: MainTab, title: String, icon: String)] {
        [
            (.today, copy.tabToday, "checkmark.circle"),
            (.timers, copy.tabTimers, "timer"),
            (.medications, copy.tabMedications, "pills"),
            (.settings, copy.tabSettings, "gearshape")
        ]
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.tab) { item in
                let selected = model.tab == item.tab
                Button {
                    model.tab = item.tab
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: selected ? .semibold : .regular))
                        Text(item.title)
                            .font(.negative(NegativeTypography.labelSmall))
                    }
                    .foregroundStyle(Color(selected ? palette.primary : palette.textSecondary))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, NegativeSpacing.s)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(selected ? [.isSelected, .isButton] : [.isButton])
                .accessibilityIdentifier("tab.\(item.tab.rawValue)")
            }
        }
        .padding(.horizontal, NegativeSpacing.xs)
        .background(Color(palette.surface))
        .overlay(alignment: .top) {
            Rectangle().fill(Color(palette.outline)).frame(height: 1)
        }
    }
}

// MARK: - Active countdown banner

struct ActiveTimerBanner: View {
    let timer: ActiveTimerState
    let copy: AppStrings
    let onPauseResume: () -> Void
    let onAddMinute: () -> Void
    let onStop: () -> Void

    @Environment(\.palette) private var palette

    private var progress: Double {
        TimerMath.progress(totalSeconds: timer.totalSeconds, remainingSeconds: timer.remainingSeconds)
    }

    private var statusText: String {
        if timer.isCompleted { return copy.timerCompleteBanner }
        return timer.isRunning ? copy.timerRunningBanner : copy.timerPausedBanner
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: NegativeSpacing.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(timer.displayLabel(copy.language))
                        .font(.negative(NegativeTypography.labelMedium))
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .foregroundStyle(Color(palette.textPrimary))
                    Text(statusText)
                        .font(.negative(NegativeTypography.labelSmall))
                        .foregroundStyle(Color(timer.isCompleted ? palette.primary : palette.textSecondary))
                }

                Spacer(minLength: 0)

                Text(TimerMath.formatSeconds(timer.remainingSeconds))
                    .font(.negative(NegativeTypography.countdownInline, monospaced: true))
                    .monospacedDigit()
                    .foregroundStyle(Color(timer.isCompleted ? palette.primary : palette.textPrimary))
                    .accessibilityIdentifier("banner.countdown")

                if !timer.isCompleted {
                    IconTap("\(timer.isRunning ? "pause" : "play")", label: copy.cdPauseResume) {
                        onPauseResume()
                    }
                    Button("+1m") { onAddMinute() }
                        .font(.negative(NegativeTypography.labelMedium))
                        .foregroundStyle(Color(palette.textPrimary))
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("banner.addMinute")
                }
                IconTap("xmark", label: copy.cdDismissTimer) { onStop() }
            }
            .padding(.horizontal, NegativeSpacing.screen)
            .padding(.vertical, NegativeSpacing.m)

            IsisProgressBar(progress: progress, height: 2)
                .accessibilityLabel(copy.cdTimerProgress)
        }
        .background(Color(timer.isCompleted ? palette.primaryContainer : palette.surfaceSubtle))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(palette.outline)).frame(height: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("timer.banner")
    }
}
