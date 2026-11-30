import Foundation

public struct SlotReminderContent: Equatable, Sendable {
    public var title: String
    public var body: String
    public var actionLabel: String

    public init(title: String, body: String, actionLabel: String) {
        self.title = title
        self.body = body
        self.actionLabel = actionLabel
    }
}

/// Pure notification copy, separated from the UserNotifications adapter so it
/// can be unit tested. Mirrors the Android `ReminderContent` contract.
public enum ReminderContent {
    private static let maxNames = 4

    public static func forSlot(
        slot: DaySlot,
        language: AppLanguage,
        medicationNames: [String]
    ) -> SlotReminderContent? {
        let names = medicationNames
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !names.isEmpty else { return nil }

        let shown = Array(names.prefix(maxNames))
        let remainder = names.count - shown.count
        let summary = shown.joined(separator: " • ") + (remainder > 0 ? " +\(remainder)" : "")

        if language == .ar {
            return SlotReminderContent(
                title: "إيزيس • موعد جرعات \(slot.titleAr)",
                body: summary,
                actionLabel: "تحديد الكل كمكتمل"
            )
        }
        return SlotReminderContent(
            title: "Isis • \(slot.titleEn) Regimen Due",
            body: summary,
            actionLabel: "Mark Slot Done"
        )
    }
}
