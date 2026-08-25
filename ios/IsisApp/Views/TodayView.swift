import SwiftUI
import IsisDomain
import NegativeTheme

/// The daily checklist: progress card, quick wait timers, slot sections with
/// reminder times, dose cards and the empty state.
public struct TodayView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var timer: TimerEngine

    @Environment(\.palette) private var palette
    private var copy: AppStrings { model.copy }

    public init(model: AppModel, timer: TimerEngine) {
        self.model = model
        self.timer = timer
    }

    private var progress: (completed: Int, total: Int) { model.todayProgress }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NegativeSpacing.xl) {
                progressCard

                if model.checklist.isEmpty {
                    emptyState
                }

                ForEach(DaySlot.allCases, id: \.self) { slot in
                    let entries = model.checklist.filter { $0.slot == slot }
                    if !entries.isEmpty {
                        slotHeader(slot)
                        ForEach(entries) { entry in
                            DoseCard(
                                entry: entry,
                                copy: copy,
                                onToggle: { model.toggle(entryKey: entry.entryKey) },
                                onOpenJournal: { model.openJournal(for: entry.medication) },
                                onStartWaitTimer: {
                                    let minutes = entry.medication.waitTimerMinutes ?? 30
                                    timer.start(
                                        id: entry.medication.id,
                                        labelEn: entry.medication.waitTimerLabelEn.isEmpty
                                            ? "\(entry.medication.nameEn) Wait"
                                            : entry.medication.waitTimerLabelEn,
                                        labelAr: entry.medication.waitTimerLabelAr.isEmpty
                                            ? copy.absorptionWaitLabelAr(entry.medication.nameAr)
                                            : entry.medication.waitTimerLabelAr,
                                        durationMinutes: minutes
                                    )
                                }
                            )
                        }
                    }
                }

                HStack {
                    Spacer()
                    Button {
                        model.resetToday()
                    } label: {
                        HStack(spacing: NegativeSpacing.xs) {
                            Image(systemName: "arrow.clockwise").font(.system(size: 12, weight: .medium))
                            Text(copy.resetToday).font(.negative(NegativeTypography.labelMedium))
                        }
                        .foregroundStyle(Color(palette.textSecondary))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("today.reset")
                }
                .padding(.top, NegativeSpacing.xs)
                .padding(.bottom, NegativeSpacing.page)
            }
            .padding(NegativeSpacing.screen)
        }
    }

    // MARK: - Progress

    private var progressCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.l) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(copy.todayProgressTitle)
                            .font(.negative(NegativeTypography.labelMedium))
                            .foregroundStyle(Color(palette.textSecondary))
                        Text("\(progress.completed) / \(progress.total)")
                            .font(.negative(NegativeTypography.titleLarge))
                            .monospacedDigit()
                            .foregroundStyle(Color(palette.textPrimary))
                            // Interpolated numbers otherwise surface as an
                            // opaque element; force a leaf with a stable label
                            // so VoiceOver and XCUITest read the fraction.
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(progress.completed) / \(progress.total)")
                            .accessibilityIdentifier("today.progressCount")
                    }

                    Spacer(minLength: NegativeSpacing.m)

                    HStack(spacing: NegativeSpacing.s) {
                        ForEach([15, 30, 45], id: \.self) { minutes in
                            Button {
                                timer.start(
                                    id: "quick_\(minutes)",
                                    labelEn: "Wait Window (\(minutes) min)",
                                    labelAr: copy.waitWindowLabel(minutes),
                                    durationMinutes: minutes
                                )
                            } label: {
                                Text("\(minutes)m")
                                    .font(.negative(NegativeTypography.labelMedium))
                                    .monospacedDigit()
                                    .foregroundStyle(Color(palette.textPrimary))
                                    .padding(.horizontal, NegativeSpacing.l)
                                    .padding(.vertical, NegativeSpacing.xs)
                                    .background(Color(palette.surface))
                                    .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                                            .strokeBorder(Color(palette.outline), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(copy.minutesLabel(minutes))
                            .accessibilityIdentifier("today.quick.\(minutes)")
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel(copy.quickWaitTimersAccessibility)
                }

                IsisProgressBar(
                    progress: progress.total > 0 ? Double(progress.completed) / Double(progress.total) : 0,
                    height: 5,
                    label: copy.cdTimerProgress
                )
                .accessibilityIdentifier("today.progressBar")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("today.progressCard")
    }

    // MARK: - Empty state

    private var emptyState: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.s) {
                Text(copy.emptyTodayTitle)
                    .font(.negative(NegativeTypography.titleMedium))
                    .foregroundStyle(Color(palette.textPrimary))
                Text(copy.emptyTodayBody)
                    .font(.negative(NegativeTypography.bodySmall))
                    .foregroundStyle(Color(palette.textSecondary))
                SecondaryButton(copy.emptyTodayAction, icon: "plus") {
                    model.tab = .medications
                }
                .padding(.top, NegativeSpacing.xs)
                .accessibilityIdentifier("today.emptyAction")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("today.empty")
    }

    // MARK: - Slot header

    private func slotHeader(_ slot: DaySlot) -> some View {
        let reminder = model.reminders.first { $0.slot == slot }
        return HStack {
            SectionHeader(slot.title(copy.language))
            Spacer()
            if let reminder, reminder.enabled {
                Text(reminder.timeLabel)
                    .font(.negative(NegativeTypography.labelSmall))
                    .monospacedDigit()
                    .foregroundStyle(Color(palette.textSecondary))
            }
        }
        .padding(.top, NegativeSpacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("today.slot.\(slot.rawValue)")
    }
}

// MARK: - Dose card

struct DoseCard: View {
    let entry: ChecklistEntry
    let copy: AppStrings
    let onToggle: () -> Void
    let onOpenJournal: () -> Void
    let onStartWaitTimer: () -> Void

    @Environment(\.palette) private var palette

    private var med: MedicationItem { entry.medication }

    private var borderColor: Color {
        if entry.isCourseExpired { return Color(palette.danger) }
        if entry.isCompleted { return Color(palette.primary).opacity(0.45) }
        return Color(palette.outline)
    }

    private var backgroundColor: Color {
        if entry.isCourseExpired { return Color(palette.dangerContainer) }
        if entry.isCompleted { return Color(palette.primaryContainer).opacity(0.35) }
        return Color(palette.surface)
    }

    var body: some View {
        HStack(alignment: .top, spacing: NegativeSpacing.xl) {
            Button(action: onToggle) {
                Image(systemName: entry.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(
                        Color(entry.isCourseExpired ? palette.danger : (entry.isCompleted ? palette.primary : palette.textSecondary))
                    )
            }
            .buttonStyle(.plain)
            .disabled(entry.isCourseExpired)
            .frame(minWidth: 32, minHeight: 32)
            .accessibilityLabel(copy.cdToggleDose)
            .accessibilityAddTraits(entry.isCompleted ? [.isSelected] : [])
            .accessibilityIdentifier("today.dose.\(entry.entryKey)")

            VStack(alignment: .leading, spacing: NegativeSpacing.m) {
                HStack(alignment: .top) {
                    Text(med.displayName(copy.language))
                        .font(.negative(NegativeTypography.titleMedium))
                        .strikethrough(entry.isCompleted || entry.isCourseExpired)
                        .foregroundStyle(Color(entry.isCompleted ? palette.textSecondary : palette.textPrimary))
                        .accessibilityIdentifier("today.doseName.\(entry.entryKey)")

                    Spacer(minLength: 0)

                    IconTap("book.closed", label: copy.cdOpenJournal, tint: Color(palette.textSecondary)) {
                        onOpenJournal()
                    }
                    .accessibilityIdentifier("today.journal.\(entry.entryKey)")
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: NegativeSpacing.s) {
                        PillTag(med.targetZone.label(copy.language))
                        PillTag(med.displayDose(copy.language))
                        if let maxDays = med.maxDays {
                            PillTag(copy.dayOfCourse(entry.currentDay, maxDays))
                        }
                    }
                }

                if entry.isCourseExpired {
                    Text(copy.courseLimitReached(med.maxDays ?? 0))
                        .font(.negative(NegativeTypography.bodySmall))
                        .fontWeight(.semibold)
                        .foregroundStyle(Color(palette.danger))
                } else {
                    Text(med.displayInstructions(copy.language))
                        .font(.negative(NegativeTypography.bodySmall))
                        .foregroundStyle(Color(palette.textSecondary))

                    let safety = med.displaySafetyNote(copy.language)
                    if !safety.isEmpty {
                        Text(safety)
                            .font(.negative(NegativeTypography.labelSmall))
                            .foregroundStyle(Color(palette.amber))
                    }

                    if let minutes = med.waitTimerMinutes, minutes > 0 {
                        SecondaryButton(copy.waitTimerButton(minutes), icon: "timer") {
                            onStartWaitTimer()
                        }
                        .padding(.top, NegativeSpacing.xxs)
                        .accessibilityIdentifier("today.waitTimer.\(entry.entryKey)")
                    }
                }
            }
        }
        .padding(NegativeSpacing.xxl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: NegativeRadius.card, style: .continuous)
                .strokeBorder(borderColor, lineWidth: 1)
        )
    }
}
