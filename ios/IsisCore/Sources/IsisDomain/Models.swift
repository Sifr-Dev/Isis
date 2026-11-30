import Foundation

// MARK: - Preferences

public enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case en
    case ar

    public var id: String { rawValue }
    public var code: String { rawValue }

    public var label: String {
        switch self {
        case .en: return "English"
        case .ar: return "العربية"
        }
    }

    /// Arabic drives right-to-left layout, mirroring the Android `LocalLayoutDirection`.
    public var isRightToLeft: Bool { self == .ar }

    public static func from(code: String?) -> AppLanguage {
        AppLanguage(rawValue: code ?? "") ?? .en
    }
}

public enum ThemePreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }
    public var code: String { rawValue }

    public static func from(code: String?) -> ThemePreference {
        ThemePreference(rawValue: code ?? "") ?? .system
    }

    /// The Android top bar cycles system -> light -> dark -> system.
    public var next: ThemePreference {
        switch self {
        case .system: return .light
        case .light: return .dark
        case .dark: return .system
        }
    }
}

// MARK: - Day slots

public enum DaySlot: String, Codable, CaseIterable, Identifiable, Sendable {
    case morning
    case midday
    case evening
    case night

    public var id: String { rawValue }

    public var titleEn: String {
        switch self {
        case .morning: return "Morning"
        case .midday: return "Midday"
        case .evening: return "Evening"
        case .night: return "Before Bed"
        }
    }

    public var titleAr: String {
        switch self {
        case .morning: return "الصباح"
        case .midday: return "الظهيرة"
        case .evening: return "المساء"
        case .night: return "قبل النوم"
        }
    }

    public var defaultHour: Int {
        switch self {
        case .morning: return 8
        case .midday: return 14
        case .evening: return 20
        case .night: return 22
        }
    }

    public var defaultMinute: Int {
        switch self {
        case .morning: return 30
        case .midday: return 0
        case .evening: return 30
        case .night: return 0
        }
    }

    public func title(_ language: AppLanguage) -> String {
        language == .ar ? titleAr : titleEn
    }

    public static func fromId(_ id: String?) -> DaySlot {
        fromIdOrNull(id) ?? .morning
    }

    public static func fromIdOrNull(_ id: String?) -> DaySlot? {
        DaySlot(rawValue: id ?? "")
    }
}

// MARK: - Target zone

public enum TargetZone: String, Codable, CaseIterable, Identifiable, Sendable {
    case scalp
    case strands
    case face
    case oral
    case body
    case other

    public var id: String { rawValue }

    public var labelEn: String {
        switch self {
        case .scalp: return "Scalp Skin Only"
        case .strands: return "Hair Strands Only"
        case .face: return "Facial Skin Only"
        case .oral: return "Oral Tablet"
        case .body: return "Affected Skin Area"
        case .other: return "As Directed"
        }
    }

    public var labelAr: String {
        switch self {
        case .scalp: return "فروة الرأس فقط"
        case .strands: return "خصلات الشعر فقط"
        case .face: return "بشرة الوجه فقط"
        case .oral: return "قرص عن طريق الفم"
        case .body: return "الجلد المصاب"
        case .other: return "حسب الإرشادات"
        }
    }

    public func label(_ language: AppLanguage) -> String {
        language == .ar ? labelAr : labelEn
    }

    public static func fromId(_ id: String?) -> TargetZone {
        TargetZone(rawValue: id ?? "") ?? .other
    }
}

// MARK: - Monograph

public struct DrugMonograph: Codable, Equatable, Sendable {
    public var sourceAuthority: String
    public var splSetId: String
    public var effectiveDate: String
    public var brandName: String
    public var genericName: String
    public var manufacturer: String
    public var route: String
    public var pharmClass: String
    public var arabicOverview: String
    public var indicationsAndUsage: String
    public var dosageAndAdministration: String
    public var contraindications: String
    public var warningsAndCautions: String
    public var adverseReactions: String
    public var drugInteractions: String
    public var clinicalPharmacology: String
    public var storageAndHandling: String

    public init(
        sourceAuthority: String = "Clinical Reference",
        splSetId: String = "",
        effectiveDate: String = "",
        brandName: String = "",
        genericName: String = "",
        manufacturer: String = "",
        route: String = "",
        pharmClass: String = "",
        arabicOverview: String = "",
        indicationsAndUsage: String = "",
        dosageAndAdministration: String = "",
        contraindications: String = "",
        warningsAndCautions: String = "",
        adverseReactions: String = "",
        drugInteractions: String = "",
        clinicalPharmacology: String = "",
        storageAndHandling: String = ""
    ) {
        self.sourceAuthority = sourceAuthority
        self.splSetId = splSetId
        self.effectiveDate = effectiveDate
        self.brandName = brandName
        self.genericName = genericName
        self.manufacturer = manufacturer
        self.route = route
        self.pharmClass = pharmClass
        self.arabicOverview = arabicOverview
        self.indicationsAndUsage = indicationsAndUsage
        self.dosageAndAdministration = dosageAndAdministration
        self.contraindications = contraindications
        self.warningsAndCautions = warningsAndCautions
        self.adverseReactions = adverseReactions
        self.drugInteractions = drugInteractions
        self.clinicalPharmacology = clinicalPharmacology
        self.storageAndHandling = storageAndHandling
    }

    private enum CodingKeys: String, CodingKey {
        case sourceAuthority, splSetId, effectiveDate, brandName, genericName,
             manufacturer, route, pharmClass, arabicOverview, indicationsAndUsage,
             dosageAndAdministration, contraindications, warningsAndCautions,
             adverseReactions, drugInteractions, clinicalPharmacology, storageAndHandling
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) -> String {
            (try? c.decodeIfPresent(String.self, forKey: key)) ?? ""
        }
        sourceAuthority = text(.sourceAuthority).isEmpty ? "Clinical Reference" : text(.sourceAuthority)
        splSetId = text(.splSetId)
        effectiveDate = text(.effectiveDate)
        brandName = text(.brandName)
        genericName = text(.genericName)
        manufacturer = text(.manufacturer)
        route = text(.route)
        pharmClass = text(.pharmClass)
        arabicOverview = text(.arabicOverview)
        indicationsAndUsage = text(.indicationsAndUsage)
        dosageAndAdministration = text(.dosageAndAdministration)
        contraindications = text(.contraindications)
        warningsAndCautions = text(.warningsAndCautions)
        adverseReactions = text(.adverseReactions)
        drugInteractions = text(.drugInteractions)
        clinicalPharmacology = text(.clinicalPharmacology)
        storageAndHandling = text(.storageAndHandling)
    }
}

// MARK: - Medication

public struct MedicationItem: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var nameEn: String
    public var nameAr: String
    public var genericName: String
    public var doseLabelEn: String
    public var doseLabelAr: String
    public var targetZone: TargetZone
    public var slots: [DaySlot]
    public var instructionsEn: String
    public var instructionsAr: String
    public var safetyNoteEn: String
    public var safetyNoteAr: String
    public var maxDays: Int?
    public var waitTimerMinutes: Int?
    public var waitTimerLabelEn: String
    public var waitTimerLabelAr: String
    public var monograph: DrugMonograph
    public var isUserAdded: Bool

    public init(
        id: String,
        nameEn: String,
        nameAr: String,
        genericName: String,
        doseLabelEn: String,
        doseLabelAr: String,
        targetZone: TargetZone,
        slots: [DaySlot],
        instructionsEn: String,
        instructionsAr: String,
        safetyNoteEn: String = "",
        safetyNoteAr: String = "",
        maxDays: Int? = nil,
        waitTimerMinutes: Int? = nil,
        waitTimerLabelEn: String = "",
        waitTimerLabelAr: String = "",
        monograph: DrugMonograph,
        isUserAdded: Bool = false
    ) {
        self.id = id
        self.nameEn = nameEn
        self.nameAr = nameAr
        self.genericName = genericName
        self.doseLabelEn = doseLabelEn
        self.doseLabelAr = doseLabelAr
        self.targetZone = targetZone
        self.slots = slots.isEmpty ? [.morning] : slots
        self.instructionsEn = instructionsEn
        self.instructionsAr = instructionsAr
        self.safetyNoteEn = safetyNoteEn
        self.safetyNoteAr = safetyNoteAr
        self.maxDays = maxDays
        self.waitTimerMinutes = waitTimerMinutes
        self.waitTimerLabelEn = waitTimerLabelEn
        self.waitTimerLabelAr = waitTimerLabelAr
        self.monograph = monograph
        self.isUserAdded = isUserAdded
    }

    public func displayName(_ language: AppLanguage) -> String {
        language == .ar && !nameAr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nameAr : nameEn
    }

    public func displayDose(_ language: AppLanguage) -> String {
        language == .ar && !doseLabelAr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? doseLabelAr : doseLabelEn
    }

    public func displayInstructions(_ language: AppLanguage) -> String {
        language == .ar && !instructionsAr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? instructionsAr : instructionsEn
    }

    public func displaySafetyNote(_ language: AppLanguage) -> String {
        language == .ar && !safetyNoteAr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? safetyNoteAr : safetyNoteEn
    }

    /// Two entries describe the same regimen item when they share a target zone
    /// and a normalised English name, so searching the same drug twice updates
    /// the row instead of duplicating it.
    public func sameRegimenEntryAs(_ other: MedicationItem) -> Bool {
        targetZone == other.targetZone && Self.normalizeName(nameEn) == Self.normalizeName(other.nameEn)
    }

    private static func normalizeName(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    private enum CodingKeys: String, CodingKey {
        case id, nameEn, nameAr, genericName, doseLabelEn, doseLabelAr, targetZone,
             slots, instructionsEn, instructionsAr, safetyNoteEn, safetyNoteAr,
             maxDays, waitTimerMinutes, waitTimerLabelEn, waitTimerLabelAr,
             monograph, isUserAdded
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) -> String {
            (try? c.decodeIfPresent(String.self, forKey: key)) ?? ""
        }

        id = text(.id)
        nameEn = text(.nameEn)
        nameAr = text(.nameAr)
        genericName = text(.genericName)
        doseLabelEn = text(.doseLabelEn)
        doseLabelAr = text(.doseLabelAr)
        targetZone = TargetZone.fromId((try? c.decodeIfPresent(String.self, forKey: .targetZone)) ?? nil)

        let slotIds = (try? c.decodeIfPresent([String].self, forKey: .slots)) ?? nil ?? []
        let parsedSlots = slotIds.map { DaySlot.fromId($0) }
        slots = parsedSlots.isEmpty ? [.morning] : parsedSlots

        instructionsEn = text(.instructionsEn)
        instructionsAr = text(.instructionsAr)
        safetyNoteEn = text(.safetyNoteEn)
        safetyNoteAr = text(.safetyNoteAr)
        maxDays = (try? c.decodeIfPresent(Int.self, forKey: .maxDays)) ?? nil
        waitTimerMinutes = (try? c.decodeIfPresent(Int.self, forKey: .waitTimerMinutes)) ?? nil
        waitTimerLabelEn = text(.waitTimerLabelEn)
        waitTimerLabelAr = text(.waitTimerLabelAr)
        monograph = (try? c.decodeIfPresent(DrugMonograph.self, forKey: .monograph)) ?? nil
            ?? DrugMonograph(sourceAuthority: "Clinical Reference")
        isUserAdded = (try? c.decodeIfPresent(Bool.self, forKey: .isUserAdded)) ?? false
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(nameEn, forKey: .nameEn)
        try c.encode(nameAr, forKey: .nameAr)
        try c.encode(genericName, forKey: .genericName)
        try c.encode(doseLabelEn, forKey: .doseLabelEn)
        try c.encode(doseLabelAr, forKey: .doseLabelAr)
        try c.encode(targetZone.rawValue, forKey: .targetZone)
        try c.encode(slots.map(\.rawValue), forKey: .slots)
        try c.encode(instructionsEn, forKey: .instructionsEn)
        try c.encode(instructionsAr, forKey: .instructionsAr)
        try c.encode(safetyNoteEn, forKey: .safetyNoteEn)
        try c.encode(safetyNoteAr, forKey: .safetyNoteAr)
        if let maxDays { try c.encode(maxDays, forKey: .maxDays) }
        if let waitTimerMinutes { try c.encode(waitTimerMinutes, forKey: .waitTimerMinutes) }
        try c.encode(waitTimerLabelEn, forKey: .waitTimerLabelEn)
        try c.encode(waitTimerLabelAr, forKey: .waitTimerLabelAr)
        try c.encode(monograph, forKey: .monograph)
        try c.encode(isUserAdded, forKey: .isUserAdded)
    }
}

// MARK: - Checklist

public struct ChecklistEntry: Identifiable, Equatable, Sendable {
    public var entryKey: String
    public var medication: MedicationItem
    public var slot: DaySlot
    public var isCompleted: Bool
    public var currentDay: Int
    public var isCourseExpired: Bool

    public var id: String { entryKey }

    public init(
        entryKey: String,
        medication: MedicationItem,
        slot: DaySlot,
        isCompleted: Bool,
        currentDay: Int,
        isCourseExpired: Bool
    ) {
        self.entryKey = entryKey
        self.medication = medication
        self.slot = slot
        self.isCompleted = isCompleted
        self.currentDay = currentDay
        self.isCourseExpired = isCourseExpired
    }
}

// MARK: - Active timer

public struct ActiveTimerState: Codable, Equatable, Sendable {
    public var id: String
    public var labelEn: String
    public var labelAr: String
    public var totalSeconds: Int
    public var remainingSeconds: Int
    /// Wall-clock deadline in milliseconds; keeps the countdown accurate across
    /// ticks, suspension and process death.
    public var endEpochMillis: Int64
    public var isRunning: Bool
    public var isCompleted: Bool

    public init(
        id: String,
        labelEn: String,
        labelAr: String,
        totalSeconds: Int,
        remainingSeconds: Int,
        endEpochMillis: Int64 = 0,
        isRunning: Bool,
        isCompleted: Bool
    ) {
        self.id = id
        self.labelEn = labelEn
        self.labelAr = labelAr
        self.totalSeconds = totalSeconds
        self.remainingSeconds = remainingSeconds
        self.endEpochMillis = endEpochMillis
        self.isRunning = isRunning
        self.isCompleted = isCompleted
    }

    public func displayLabel(_ language: AppLanguage) -> String {
        language == .ar && !labelAr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? labelAr : labelEn
    }

    private enum CodingKeys: String, CodingKey {
        case id, labelEn, labelAr, totalSeconds, remainingSeconds,
             endEpochMillis, isRunning, isCompleted
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? ""
        labelEn = (try? c.decodeIfPresent(String.self, forKey: .labelEn)) ?? ""
        labelAr = (try? c.decodeIfPresent(String.self, forKey: .labelAr)) ?? ""
        totalSeconds = max(0, (try? c.decodeIfPresent(Int.self, forKey: .totalSeconds)) ?? 0)
        remainingSeconds = max(0, (try? c.decodeIfPresent(Int.self, forKey: .remainingSeconds)) ?? 0)
        endEpochMillis = (try? c.decodeIfPresent(Int64.self, forKey: .endEpochMillis)) ?? 0
        isRunning = (try? c.decodeIfPresent(Bool.self, forKey: .isRunning)) ?? false
        isCompleted = (try? c.decodeIfPresent(Bool.self, forKey: .isCompleted)) ?? false
    }
}

// MARK: - Reminders

public struct ReminderConfig: Codable, Equatable, Sendable {
    public var slot: DaySlot
    public var hour: Int
    public var minute: Int
    public var enabled: Bool

    public init(slot: DaySlot, hour: Int, minute: Int, enabled: Bool = true) {
        self.slot = slot
        self.hour = hour
        self.minute = minute
        self.enabled = enabled
    }

    /// Reminder times are user input; always persist a valid clock time.
    public func normalized() -> ReminderConfig {
        ReminderConfig(
            slot: slot,
            hour: min(max(hour, 0), 23),
            minute: min(max(minute, 0), 59),
            enabled: enabled
        )
    }

    /// "08:30" with fixed-width Latin digits, matching the Android tabular clock.
    public var timeLabel: String {
        let normalized = normalized()
        return String(format: "%02d:%02d", normalized.hour, normalized.minute)
    }
}
