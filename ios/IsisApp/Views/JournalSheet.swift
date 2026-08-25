import SwiftUI
import IsisDomain
import NegativeTheme

/// The full drug journal (monograph) sheet with its own language toggle and an
/// in-monograph filter, matching the Android `CanonicalJournalSheet`.
public struct JournalSheet: View {
    let payload: JournalPayload
    let initialLanguage: AppLanguage
    let copy: AppStrings
    let onAddToRegimen: () -> Void
    let onDismiss: () -> Void

    @Environment(\.palette) private var palette
    @State private var journalLanguage: AppLanguage
    @State private var filter = ""

    public init(
        payload: JournalPayload,
        initialLanguage: AppLanguage,
        copy: AppStrings,
        onAddToRegimen: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.payload = payload
        self.initialLanguage = initialLanguage
        self.copy = copy
        self.onAddToRegimen = onAddToRegimen
        self.onDismiss = onDismiss
        _journalLanguage = State(initialValue: initialLanguage)
    }

    private var journalCopy: AppStrings { AppStrings(journalLanguage) }
    private var mono: DrugMonograph { payload.monograph }

    private struct Section: Identifiable {
        let id: String
        let heading: String
        let body: String
    }

    private var sections: [Section] {
        let text = journalCopy
        var list: [Section] = []
        if !mono.arabicOverview.isEmpty && journalLanguage == .ar {
            list.append(Section(id: "overview", heading: text.journalArabicOverviewHeading, body: mono.arabicOverview))
        }
        if !mono.indicationsAndUsage.isEmpty {
            list.append(Section(id: "indications", heading: text.journalIndications, body: mono.indicationsAndUsage))
        }
        if !mono.dosageAndAdministration.isEmpty {
            list.append(Section(id: "dosage", heading: text.journalDosage, body: mono.dosageAndAdministration))
        }
        if !mono.contraindications.isEmpty {
            list.append(Section(id: "contraindications", heading: text.journalContraindications, body: mono.contraindications))
        }
        if !mono.warningsAndCautions.isEmpty {
            list.append(Section(id: "warnings", heading: text.journalWarnings, body: mono.warningsAndCautions))
        }
        if !mono.adverseReactions.isEmpty {
            list.append(Section(id: "adverse", heading: text.journalAdverse, body: mono.adverseReactions))
        }
        if !mono.drugInteractions.isEmpty {
            list.append(Section(id: "interactions", heading: text.journalInteractions, body: mono.drugInteractions))
        }
        if !mono.clinicalPharmacology.isEmpty {
            list.append(Section(id: "pharmacology", heading: text.journalPharmacology, body: mono.clinicalPharmacology))
        }
        if !mono.storageAndHandling.isEmpty {
            list.append(Section(id: "storage", heading: text.journalStorage, body: mono.storageAndHandling))
        }
        if !mono.arabicOverview.isEmpty && journalLanguage == .en {
            list.append(Section(id: "overview-en", heading: text.journalArabicOverviewHeading, body: mono.arabicOverview))
        }
        return list
    }

    private var filteredSections: [Section] {
        let keyword = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return sections }
        return sections.filter {
            $0.heading.localizedCaseInsensitiveContains(keyword)
                || $0.body.localizedCaseInsensitiveContains(keyword)
        }
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NegativeSpacing.l) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mono.sourceAuthority)
                                .font(.negative(NegativeTypography.labelSmall))
                                .foregroundStyle(Color(palette.primary))
                            Text(title)
                                .font(.negative(NegativeTypography.titleLarge))
                                .foregroundStyle(Color(palette.textPrimary))
                                .accessibilityIdentifier("journal.title")
                        }
                        Spacer(minLength: NegativeSpacing.m)
                        Button {
                            journalLanguage = journalLanguage == .en ? .ar : .en
                        } label: {
                            Text(journalCopy.journalLanguageToggle)
                                .font(.negative(NegativeTypography.labelMedium))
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
                        .accessibilityIdentifier("journal.language")
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: NegativeSpacing.s) {
                            if !mono.genericName.isEmpty { PillTag("INN: \(mono.genericName)") }
                            if !mono.route.isEmpty { PillTag(mono.route) }
                            if !mono.splSetId.isEmpty { PillTag("ID: \(String(mono.splSetId.prefix(14)))") }
                            if !mono.effectiveDate.isEmpty { PillTag("Rev: \(mono.effectiveDate)") }
                        }
                    }

                    HStack(spacing: NegativeSpacing.s) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14))
                            .foregroundStyle(Color(palette.textSecondary))
                        TextField(journalCopy.journalFilterPlaceholder, text: $filter)
                            .font(.negative(NegativeTypography.bodySmall))
                            .foregroundStyle(Color(palette.textPrimary))
                            .accessibilityIdentifier("journal.filter")
                        if !filter.isEmpty {
                            Button {
                                filter = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(Color(palette.textSecondary))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(journalCopy.cdClearFilter)
                            .accessibilityIdentifier("journal.clearFilter")
                        }
                    }
                    .padding(.horizontal, NegativeSpacing.l)
                    .padding(.vertical, NegativeSpacing.m)
                    .background(Color(palette.surface))
                    .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                            .strokeBorder(Color(palette.outline), lineWidth: 1)
                    )

                    if payload.canAddToRegimen {
                        PrimaryButton(journalCopy.addThisMedication, icon: "plus") {
                            onAddToRegimen()
                        }
                        .accessibilityIdentifier("journal.addToRegimen")
                    }

                    Divider().overlay(Color(palette.outline))

                    if filteredSections.isEmpty {
                        Text(journalCopy.journalNoMatches)
                            .font(.negative(NegativeTypography.bodySmall))
                            .foregroundStyle(Color(palette.textSecondary))
                            .accessibilityIdentifier("journal.noMatches")
                    } else {
                        ForEach(filteredSections) { section in
                            VStack(alignment: .leading, spacing: NegativeSpacing.xs) {
                                Text(section.heading)
                                    .font(.negative(NegativeTypography.titleMedium))
                                    .foregroundStyle(Color(palette.primary))
                                Text(section.body)
                                    .font(.negative(NegativeTypography.bodyMedium))
                                    .foregroundStyle(Color(palette.textPrimary))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Divider().overlay(Color(palette.outline).opacity(0.5))
                        }
                    }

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
                        .accessibilityIdentifier("journal.close")
                }
            }
        }
    }

    private var title: String {
        if journalLanguage == .ar && !payload.titleAr.isEmpty { return payload.titleAr }
        return payload.titleEn
    }
}
