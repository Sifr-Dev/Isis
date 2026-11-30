import SwiftUI
import UIKit
import IsisDomain
import NegativeTheme

/// The add/edit medication sheet. Field defaults and validation mirror the
/// Android `AddMedicationSheet` exactly, including the minimum-one-slot rule and
/// the fallbacks for blank names, doses and instructions.
public struct AddMedicationSheet: View {
    let draft: AddMedicationDraft
    let copy: AppStrings
    let onSave: (MedicationItem) -> Void
    let onDismiss: () -> Void

    @Environment(\.palette) private var palette

    @State private var nameEn = ""
    @State private var nameAr = ""
    @State private var doseLabel = ""
    @State private var selectedZone: TargetZone
    @State private var selectedSlots: Set<DaySlot> = [.morning]
    @State private var courseDaysText = ""
    @State private var waitMinutesText = ""
    @State private var instructions = ""

    public init(
        draft: AddMedicationDraft,
        copy: AppStrings,
        onSave: @escaping (MedicationItem) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.draft = draft
        self.copy = copy
        self.onSave = onSave
        self.onDismiss = onDismiss
        _nameEn = State(initialValue: draft.nameEn)
        _nameAr = State(initialValue: draft.nameAr)
        _doseLabel = State(initialValue: copy.defaultDose)
        _selectedZone = State(initialValue: draft.suggestedZone)
    }

    private var trimmedDose: String {
        doseLabel.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var courseDays: Int? {
        guard let value = Int(courseDaysText), value > 0 else { return nil }
        return value
    }

    private var waitMinutes: Int? {
        guard let value = Int(waitMinutesText), value > 0 else { return nil }
        return value
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NegativeSpacing.xl) {
                    Text(copy.addSheetTitle)
                        .font(.negative(NegativeTypography.titleLarge))
                        .foregroundStyle(Color(palette.textPrimary))
                        .accessibilityAddTraits(.isHeader)

                    IsisTextField(copy.nameEnLabel, text: $nameEn)
                        .accessibilityIdentifier("add.nameEn")

                    IsisTextField(copy.nameArLabel, text: $nameAr)
                        .accessibilityIdentifier("add.nameAr")

                    IsisTextField(copy.doseLabel, text: $doseLabel)
                        .accessibilityIdentifier("add.dose")

                    FieldLabel(copy.targetZoneLabel)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: NegativeSpacing.s) {
                            ForEach(TargetZone.allCases, id: \.self) { zone in
                                ChoiceChip(zone.label(copy.language), isSelected: selectedZone == zone) {
                                    selectedZone = zone
                                }
                                .accessibilityIdentifier("add.zone.\(zone.rawValue)")
                            }
                        }
                    }

                    FieldLabel(copy.slotsLabel)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: NegativeSpacing.s) {
                            ForEach(DaySlot.allCases, id: \.self) { slot in
                                ChoiceChip(slot.title(copy.language), isSelected: selectedSlots.contains(slot)) {
                                    toggleSlot(slot)
                                }
                                .accessibilityIdentifier("add.slot.\(slot.rawValue)")
                            }
                        }
                    }

                    HStack(spacing: NegativeSpacing.m) {
                        IsisTextField(copy.courseDaysLabel, text: Binding(
                            get: { courseDaysText },
                            set: { courseDaysText = $0.filter(\.isNumber) }
                        ))
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("add.courseDays")

                        IsisTextField(copy.waitTimerFieldLabel, text: Binding(
                            get: { waitMinutesText },
                            set: { waitMinutesText = $0.filter(\.isNumber) }
                        ))
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("add.waitMinutes")
                    }

                    IsisTextField(copy.instructionsLabel, text: $instructions)
                        .multiline()
                        .accessibilityIdentifier("add.instructions")

                    PrimaryButton(copy.saveToRegimen, icon: "checkmark") {
                        onSave(buildMedication())
                    }
                    .accessibilityIdentifier("add.save")

                    Spacer(minLength: NegativeSpacing.page)
                }
                .padding(.horizontal, NegativeSpacing.screen)
                .padding(.vertical, NegativeSpacing.l)
            }
            .background(Color(palette.background).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(copy.close) { onDismiss() }
                        .accessibilityIdentifier("add.close")
                }
            }
        }
    }

    private func toggleSlot(_ slot: DaySlot) {
        if selectedSlots.contains(slot) {
            // At least one daily slot must remain selected, as on Android.
            guard selectedSlots.count > 1 else { return }
            selectedSlots.remove(slot)
        } else {
            selectedSlots.insert(slot)
        }
    }

    /// Builds the persisted item with the Android fallbacks applied. Both
    /// language columns are filled independently, so switching the app language
    /// later still shows a sane Arabic/English label.
    func buildMedication() -> MedicationItem {
        let finalEn = firstNonBlank(nameEn, nameAr, copy.customMedicationFallback)
        let finalAr = firstNonBlank(nameAr, finalEn)
        let dose = trimmedDose.isEmpty ? AppStrings(.en).asPrescribed : trimmedDose
        let doseAr = trimmedDose.isEmpty ? AppStrings(.ar).asPrescribed : trimmedDose
        let notes = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
        let minutes = waitMinutes

        return MedicationItem(
            id: "user_\(String(UUID().uuidString.prefix(8)).lowercased())",
            nameEn: finalEn,
            nameAr: finalAr,
            genericName: draft.genericName.isEmpty ? finalEn : draft.genericName,
            doseLabelEn: dose,
            doseLabelAr: doseAr,
            targetZone: selectedZone,
            slots: DaySlot.allCases.filter { selectedSlots.contains($0) },
            instructionsEn: notes.isEmpty ? AppStrings(.en).defaultInstructions(dose) : notes,
            instructionsAr: notes.isEmpty ? AppStrings(.ar).defaultInstructions(dose) : notes,
            maxDays: courseDays,
            waitTimerMinutes: minutes,
            waitTimerLabelEn: minutes == nil ? "" : AppStrings(.en).absorptionWaitLabelEn(finalEn),
            waitTimerLabelAr: minutes == nil ? "" : AppStrings(.ar).absorptionWaitLabelAr(finalAr),
            monograph: draft.monograph,
            isUserAdded: true
        )
    }

    private func firstNonBlank(_ values: String...) -> String {
        for value in values where !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return copy.customMedicationFallback
    }
}
