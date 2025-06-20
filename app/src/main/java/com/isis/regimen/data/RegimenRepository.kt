package com.isis.regimen.data

import android.content.Context
import com.isis.regimen.model.ActiveTimerState
import com.isis.regimen.model.AppLanguage
import com.isis.regimen.model.ChecklistEntry
import com.isis.regimen.model.DaySlot
import com.isis.regimen.model.DefaultRegimenCatalog
import com.isis.regimen.model.MedicationItem
import com.isis.regimen.model.ReminderConfig
import com.isis.regimen.model.ThemePreference
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/**
 * Single source of truth for regimen state.
 *
 * All storage goes through [KeyValueStore] so the repository can be exercised by
 * JVM tests with an in-memory store. [today] is injectable for deterministic
 * date-dependent tests.
 */
class RegimenRepository(
    private val store: KeyValueStore,
    private val today: () -> LocalDate = { LocalDate.now() },
    seedDefaults: Boolean = true
) {

    constructor(context: Context) : this(regimenStore(context))

    init {
        if (seedDefaults) ensureInitialized()
    }

    companion object {
        const val PREFERENCES_NAME = "isis_regimen_prefs_v2"

        private const val KEY_LANGUAGE = "language"
        private const val KEY_THEME = "theme"
        private const val KEY_START_DATE = "start_date"
        private const val KEY_MEDICATIONS = "medications_json"
        private const val KEY_VIBRATION = "vibration_enabled"
        private const val KEY_ACTIVE_TIMER = "active_timer_json"
        private const val KEY_DISCLAIMER_ACCEPTED = "disclaimer_accepted_v1"
        private const val KEY_DONE_DATES = "done_dates"
        private const val PREFIX_DONE = "done_"
        private const val PREFIX_REMINDER_H = "rem_hour_"
        private const val PREFIX_REMINDER_M = "rem_min_"
        private const val PREFIX_REMINDER_EN = "rem_enabled_"

        /** Keep completion history bounded instead of accumulating forever. */
        const val COMPLETION_HISTORY_DAYS = 30L
    }

    fun ensureInitialized() {
        if (!store.contains(KEY_START_DATE)) {
            store.putString(KEY_START_DATE, today().toString())
        }
        if (!store.contains(KEY_MEDICATIONS)) {
            saveMedications(DefaultRegimenCatalog.defaultMedications())
        }
    }

    fun getLanguage(): AppLanguage =
        AppLanguage.fromCode(store.getString(KEY_LANGUAGE, AppLanguage.EN.code))

    fun setLanguage(lang: AppLanguage) {
        store.putString(KEY_LANGUAGE, lang.code)
    }

    fun getThemePreference(): ThemePreference =
        ThemePreference.fromCode(store.getString(KEY_THEME, ThemePreference.SYSTEM.code))

    fun setThemePreference(theme: ThemePreference) {
        store.putString(KEY_THEME, theme.code)
    }

    fun isVibrationEnabled(): Boolean = store.getBoolean(KEY_VIBRATION, true)

    fun setVibrationEnabled(enabled: Boolean) {
        store.putBoolean(KEY_VIBRATION, enabled)
    }

    fun hasAcceptedDisclaimer(): Boolean = store.getBoolean(KEY_DISCLAIMER_ACCEPTED, false)

    fun setDisclaimerAccepted(accepted: Boolean) {
        store.putBoolean(KEY_DISCLAIMER_ACCEPTED, accepted)
    }

    fun getStartDate(): LocalDate {
        val raw = store.getString(KEY_START_DATE, null) ?: return today()
        return try {
            LocalDate.parse(raw)
        } catch (_: Exception) {
            today()
        }
    }

    fun setStartDate(date: LocalDate) {
        store.putString(KEY_START_DATE, date.toString())
    }

    /** Protocol day is 1-based. A start date in the future still reports day 1. */
    fun getCurrentProtocolDay(onDate: LocalDate = today()): Int {
        val diff = ChronoUnit.DAYS.between(getStartDate(), onDate).toInt()
        return (diff + 1).coerceAtLeast(1)
    }

    fun getMedications(): List<MedicationItem> {
        val raw = store.getString(KEY_MEDICATIONS, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            val list = mutableListOf<MedicationItem>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                // A single corrupt row must not discard the rest of the regimen.
                runCatching { MedicationItem.fromJson(obj) }
                    .getOrNull()
                    ?.takeIf { it.id.isNotBlank() }
                    ?.let(list::add)
            }
            list
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun saveMedications(meds: List<MedicationItem>) {
        val arr = JSONArray()
        meds.forEach { med ->
            runCatching { arr.put(med.toJson()) }
        }
        store.putString(KEY_MEDICATIONS, arr.toString())
    }

    fun addOrUpdateMedication(item: MedicationItem) {
        val current = getMedications().toMutableList()
        val existingIdx = current.indexOfFirst {
            it.id == item.id || it.sameRegimenEntryAs(item)
        }
        if (existingIdx >= 0) {
            // Adding the same drug again updates the existing dose instead of
            // creating a duplicate checklist row.
            current[existingIdx] = item.copy(id = current[existingIdx].id)
        } else {
            current.add(item)
        }
        saveMedications(current)
    }

    fun removeMedication(medId: String) {
        saveMedications(getMedications().filterNot { it.id == medId })
    }

    fun resetDefaultMedications() {
        saveMedications(DefaultRegimenCatalog.defaultMedications())
    }

    fun getDailyChecklist(date: LocalDate = today()): List<ChecklistEntry> {
        val dayNum = getCurrentProtocolDay(date)
        val completedSet = getCompletedEntryKeys(date)
        val meds = getMedications()

        val entries = mutableListOf<ChecklistEntry>()
        for (slot in DaySlot.entries) {
            for (med in meds) {
                if (slot !in med.slots) continue
                val key = entryKey(med.id, slot)
                val expired = med.maxDays != null && dayNum > med.maxDays
                entries.add(
                    ChecklistEntry(
                        entryKey = key,
                        medication = med,
                        slot = slot,
                        isCompleted = key in completedSet,
                        currentDay = dayNum,
                        isCourseExpired = expired
                    )
                )
            }
        }
        return entries
    }

    fun entryKey(medicationId: String, slot: DaySlot): String = "${medicationId}_${slot.id}"

    fun getCompletedEntryKeys(date: LocalDate = today()): Set<String> =
        store.getStringSet("$PREFIX_DONE$date", emptySet())

    fun toggleEntryCompletion(entryKey: String, date: LocalDate = today()): Boolean {
        val current = getCompletedEntryKeys(date).toMutableSet()
        val newState = if (entryKey in current) {
            current.remove(entryKey)
            false
        } else {
            current.add(entryKey)
            true
        }
        writeCompleted(date, current)
        return newState
    }

    fun markEntryCompleted(entryKey: String, date: LocalDate = today()) {
        val current = getCompletedEntryKeys(date).toMutableSet()
        current.add(entryKey)
        writeCompleted(date, current)
    }

    /** Completes every active dose for a reminder slot; returns the touched keys. */
    fun markSlotCompleted(slot: DaySlot, date: LocalDate = today()): Set<String> {
        val entries = getDailyChecklist(date)
            .filter { it.slot == slot && !it.isCourseExpired && !it.isCompleted }
        if (entries.isEmpty()) return emptySet()
        val current = getCompletedEntryKeys(date).toMutableSet()
        entries.forEach { current.add(it.entryKey) }
        writeCompleted(date, current)
        return entries.mapTo(linkedSetOf()) { it.entryKey }
    }

    fun clearTodayChecklist(date: LocalDate = today()) {
        store.remove("$PREFIX_DONE$date")
        removeCompletionDate(date)
    }

    private fun writeCompleted(date: LocalDate, keys: Set<String>) {
        store.putStringSet("$PREFIX_DONE$date", keys)
        val dates = store.getStringSet(KEY_DONE_DATES, emptySet()).toMutableSet()
        dates.add(date.toString())
        store.putStringSet(KEY_DONE_DATES, dates)
        pruneCompletionHistory()
    }

    private fun removeCompletionDate(date: LocalDate) {
        val dates = store.getStringSet(KEY_DONE_DATES, emptySet()).toMutableSet()
        dates.remove(date.toString())
        store.putStringSet(KEY_DONE_DATES, dates)
    }

    /** Drops completion keys older than [COMPLETION_HISTORY_DAYS] (best effort). */
    fun pruneCompletionHistory(reference: LocalDate = today()) {
        val cutoff = reference.minusDays(COMPLETION_HISTORY_DAYS)
        val dates = store.getStringSet(KEY_DONE_DATES, emptySet())
        val retained = mutableSetOf<String>()
        var changed = false
        for (raw in dates) {
            val date = runCatching { LocalDate.parse(raw) }.getOrNull()
            if (date == null) {
                // Unknown/corrupt marker: drop it rather than keep it forever.
                changed = true
                continue
            }
            if (date.isBefore(cutoff)) {
                store.remove("$PREFIX_DONE$date")
                changed = true
            } else {
                retained.add(raw)
            }
        }
        if (changed) store.putStringSet(KEY_DONE_DATES, retained)
    }

    fun getReminderConfig(slot: DaySlot): ReminderConfig {
        val h = store.getInt("$PREFIX_REMINDER_H${slot.id}", slot.defaultHour).coerceIn(0, 23)
        val m = store.getInt("$PREFIX_REMINDER_M${slot.id}", slot.defaultMinute).coerceIn(0, 59)
        val enabled = store.getBoolean("$PREFIX_REMINDER_EN${slot.id}", true)
        return ReminderConfig(slot = slot, hour = h, minute = m, enabled = enabled)
    }

    fun getAllReminders(): List<ReminderConfig> =
        DaySlot.entries.map { getReminderConfig(it) }

    fun saveReminderConfig(config: ReminderConfig) {
        val normalized = config.normalized()
        store.putInt("$PREFIX_REMINDER_H${normalized.slot.id}", normalized.hour)
        store.putInt("$PREFIX_REMINDER_M${normalized.slot.id}", normalized.minute)
        store.putBoolean("$PREFIX_REMINDER_EN${normalized.slot.id}", normalized.enabled)
    }

    fun saveActiveTimer(timer: ActiveTimerState?) {
        if (timer == null) {
            store.remove(KEY_ACTIVE_TIMER)
            return
        }
        val obj = JSONObject().apply {
            put("id", timer.id)
            put("labelEn", timer.labelEn)
            put("labelAr", timer.labelAr)
            put("totalSeconds", timer.totalSeconds)
            put("remainingSeconds", timer.remainingSeconds)
            put("endEpochMillis", timer.endEpochMillis)
            put("isRunning", timer.isRunning)
            put("isCompleted", timer.isCompleted)
        }
        store.putString(KEY_ACTIVE_TIMER, obj.toString())
    }

    fun getActiveTimer(): ActiveTimerState? {
        val raw = store.getString(KEY_ACTIVE_TIMER, null) ?: return null
        return try {
            val obj = JSONObject(raw)
            ActiveTimerState(
                id = obj.optString("id"),
                labelEn = obj.optString("labelEn"),
                labelAr = obj.optString("labelAr"),
                totalSeconds = obj.optInt("totalSeconds").coerceAtLeast(0),
                remainingSeconds = obj.optInt("remainingSeconds").coerceAtLeast(0),
                endEpochMillis = obj.optLong("endEpochMillis", 0L),
                isRunning = obj.optBoolean("isRunning", false),
                isCompleted = obj.optBoolean("isCompleted", false)
            )
        } catch (_: Exception) {
            null
        }
    }
}
