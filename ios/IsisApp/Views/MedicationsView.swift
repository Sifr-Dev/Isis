import SwiftUI
import IsisDomain
import NegativeTheme

/// Drug search plus the user's active regimen, mirroring the Android
/// "Drugs" tab in one scroll surface.
public struct MedicationsView: View {
    @ObservedObject var model: AppModel

    @Environment(\.palette) private var palette

    private var copy: AppStrings { model.copy }

    private var suggestions: [String] {
        model.language == .ar
            ? ["فيناستورا", "مينوكسيديل", "فيوسي زون", "أليرفين", "بانادول", "أوجمنتين"]
            : ["Finasteride", "Minoxidil", "Betamethasone", "Chlorpheniramine", "فيناستورا", "مينوكسيديل"]
    }

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NegativeSpacing.xl) {
                searchCard
                searchState
                savedRegimen
            }
            .padding(NegativeSpacing.screen)
        }
    }

    // MARK: - Search card

    private var searchCard: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.s) {
                Text(copy.searchTitle)
                    .font(.negative(NegativeTypography.titleMedium))
                    .foregroundStyle(Color(palette.textPrimary))
                    .accessibilityAddTraits(.isHeader)

                Text(copy.searchSubtitle)
                    .font(.negative(NegativeTypography.bodySmall))
                    .foregroundStyle(Color(palette.textSecondary))

                HStack(spacing: NegativeSpacing.m) {
                    TextField(copy.searchPlaceholder, text: $model.searchQuery)
                        .font(.negative(NegativeTypography.bodySmall))
                        .foregroundStyle(Color(palette.textPrimary))
                        .submitLabel(.search)
                        .onSubmit { model.submitSearch() }
                        .padding(.horizontal, NegativeSpacing.l)
                        .padding(.vertical, NegativeSpacing.m)
                        .background(Color(palette.surface))
                        .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: NegativeRadius.control, style: .continuous)
                                .strokeBorder(Color(palette.outline), lineWidth: 1)
                        )
                        .overlay(alignment: .trailing) {
                            if !model.searchQuery.isEmpty {
                                Button {
                                    model.clearSearch()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 15))
                                        .foregroundStyle(Color(palette.textSecondary))
                                        .padding(.trailing, NegativeSpacing.m)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(copy.clearSearch)
                                .accessibilityIdentifier("medications.clearSearch")
                            }
                        }
                        .accessibilityIdentifier("medications.searchField")

                    Button {
                        model.submitSearch()
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color(palette.onPrimary))
                            .frame(width: 44, height: 44)
                            .background(Color(palette.primary))
                            .clipShape(RoundedRectangle(cornerRadius: NegativeRadius.button, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(copy.searchAction)
                    .accessibilityIdentifier("medications.searchButton")
                }
                .padding(.top, NegativeSpacing.s)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: NegativeSpacing.s) {
                        ForEach(Array(suggestions.enumerated()), id: \.offset) { index, suggestion in
                            Button {
                                model.searchQuery = suggestion
                                model.submitSearch()
                            } label: {
                                Text(suggestion)
                                    .font(.negative(NegativeTypography.labelSmall))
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
                            .accessibilityIdentifier("medications.suggestion.\(index)")
                        }
                    }
                }
                .padding(.top, NegativeSpacing.xxs)
            }
        }
    }

    // MARK: - Search states

    @ViewBuilder
    private var searchState: some View {
        switch model.searchPhase {
        case .idle:
            EmptyView()
        case .loading:
            HStack(spacing: NegativeSpacing.l) {
                ProgressView()
                Text(copy.searching)
                    .font(.negative(NegativeTypography.bodySmall))
                    .foregroundStyle(Color(palette.textSecondary))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, NegativeSpacing.xl)
            .accessibilityIdentifier("medications.loading")

        case .failed(let detail):
            ErrorBanner(copy.searchFailed(detail))
                .accessibilityIdentifier("medications.error")

        case .empty(let query):
            PanelCard {
                HStack(spacing: NegativeSpacing.m) {
                    Text(copy.noSearchResults(query))
                        .font(.negative(NegativeTypography.bodySmall))
                        .foregroundStyle(Color(palette.textSecondary))
                    Spacer(minLength: 0)
                    SecondaryButton(copy.addManually) {
                        model.startAddingCustomMedication()
                    }
                    .accessibilityIdentifier("medications.addManually")
                }
            }
            .accessibilityIdentifier("medications.noResults")

        case .results(let hits):
            ForEach(hits) { hit in
                SearchResultCard(
                    hit: hit,
                    copy: copy,
                    onReadJournal: { model.openJournal(for: hit) },
                    onAdd: { model.startAdding(from: hit) }
                )
            }
        }
    }

    // MARK: - Saved regimen

    private var savedRegimen: some View {
        VStack(alignment: .leading, spacing: NegativeSpacing.xl) {
            HStack {
                Text(copy.activeRegimenCount(model.medications.count))
                    .font(.negative(NegativeTypography.titleMedium))
                    .foregroundStyle(Color(palette.textPrimary))
                    .accessibilityIdentifier("medications.count")
                Spacer()
                SecondaryButton(copy.customDrug, icon: "plus") {
                    model.startAddingCustomMedication()
                }
                .accessibilityIdentifier("medications.customAdd")
            }

            ForEach(model.medications) { medication in
                SavedMedicationCard(
                    medication: medication,
                    copy: copy,
                    onReadJournal: { model.openJournal(for: medication) },
                    onDelete: { model.removeMedication(medication.id) }
                )
            }
        }
        .padding(.top, NegativeSpacing.xs)
    }
}

// MARK: - Cards

struct SearchResultCard: View {
    let hit: DrugSearchResult
    let copy: AppStrings
    let onReadJournal: () -> Void
    let onAdd: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        PanelCard(border: Color(palette.primary).opacity(0.45)) {
            VStack(alignment: .leading, spacing: NegativeSpacing.xs) {
                Text(hit.monograph.sourceAuthority)
                    .font(.negative(NegativeTypography.labelSmall))
                    .foregroundStyle(Color(palette.primary))

                Text(hit.title(copy.language))
                    .font(.negative(NegativeTypography.titleMedium))
                    .foregroundStyle(Color(palette.textPrimary))

                if !hit.pharmClass.isEmpty {
                    Text(hit.pharmClass)
                        .font(.negative(NegativeTypography.bodySmall))
                        .foregroundStyle(Color(palette.textSecondary))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: NegativeSpacing.s) {
                        if !hit.route.isEmpty { PillTag(hit.route) }
                        if !hit.manufacturer.isEmpty { PillTag(String(hit.manufacturer.prefix(28))) }
                    }
                }
                .padding(.top, NegativeSpacing.xxs)

                if copy.language == .ar && !hit.monograph.arabicOverview.isEmpty {
                    Text(hit.monograph.arabicOverview)
                        .font(.negative(NegativeTypography.bodySmall))
                        .foregroundStyle(Color(palette.textPrimary))
                        .padding(.top, NegativeSpacing.xs)
                }

                HStack(spacing: NegativeSpacing.m) {
                    SecondaryButton(copy.readFullJournal, icon: "book.closed") {
                        onReadJournal()
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("medications.readJournal.\(hit.id)")

                    PrimaryButton(copy.addToRegimen, icon: "plus") {
                        onAdd()
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("medications.add.\(hit.id)")
                }
                .padding(.top, NegativeSpacing.s)
            }
        }
        .accessibilityIdentifier("medications.result.\(hit.id)")
    }
}

struct SavedMedicationCard: View {
    let medication: MedicationItem
    let copy: AppStrings
    let onReadJournal: () -> Void
    let onDelete: () -> Void

    @Environment(\.palette) private var palette

    private var slotSummary: String {
        medication.slots.map { $0.title(copy.language) }.joined(separator: ", ")
    }

    var body: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: NegativeSpacing.m) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(medication.displayName(copy.language))
                            .font(.negative(NegativeTypography.titleMedium))
                            .foregroundStyle(Color(palette.textPrimary))
                        Text("\(medication.genericName) • \(medication.displayDose(copy.language))")
                            .font(.negative(NegativeTypography.bodySmall))
                            .foregroundStyle(Color(palette.textSecondary))
                    }
                    Spacer(minLength: 0)
                    if medication.isUserAdded {
                        IconTap("trash", label: copy.cdRemoveMedication, tint: Color(palette.textSecondary)) {
                            onDelete()
                        }
                        .accessibilityIdentifier("medications.delete.\(medication.id)")
                    }
                }

                HStack(alignment: .center) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: NegativeSpacing.s) {
                            PillTag(medication.targetZone.label(copy.language))
                            PillTag(slotSummary)
                        }
                    }
                    Spacer(minLength: 0)
                    Button(action: onReadJournal) {
                        HStack(spacing: NegativeSpacing.xs) {
                            Image(systemName: "book.closed").font(.system(size: 13))
                            Text(copy.fullJournal).font(.negative(NegativeTypography.labelMedium))
                        }
                        .foregroundStyle(Color(palette.textPrimary))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("medications.journal.\(medication.id)")
                }
            }
        }
        .accessibilityIdentifier("medications.saved.\(medication.id)")
    }
}
