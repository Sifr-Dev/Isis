package com.isis.regimen.notifications

import com.isis.regimen.model.AppLanguage
import com.isis.regimen.model.DaySlot

data class SlotReminderContent(
    val title: String,
    val body: String,
    val actionLabel: String
)

/**
 * Pure notification copy, separated from Android notification construction so it
 * can be unit tested.
 */
object ReminderContent {

    private const val MAX_NAMES = 4

    fun forSlot(
        slot: DaySlot,
        language: AppLanguage,
        medicationNames: List<String>
    ): SlotReminderContent? {
        val names = medicationNames.map { it.trim() }.filter { it.isNotEmpty() }
        if (names.isEmpty()) return null

        val shown = names.take(MAX_NAMES)
        val summary = shown.joinToString(" • ") +
            if (names.size > MAX_NAMES) " +${names.size - MAX_NAMES}" else ""

        return if (language == AppLanguage.AR) {
            SlotReminderContent(
                title = "إيزيس • موعد جرعات ${slot.titleAr}",
                body = summary,
                actionLabel = "تحديد الكل كمكتمل"
            )
        } else {
            SlotReminderContent(
                title = "Isis • ${slot.titleEn} Regimen Due",
                body = summary,
                actionLabel = "Mark Slot Done"
            )
        }
    }
}
