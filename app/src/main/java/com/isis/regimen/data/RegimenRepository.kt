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

class RegimenRepository(context: Context) {

    private val prefs = context.getSharedPreferences("isis_regimen_prefs_v2", Context.MODE_PRIVATE)

    companion object {
        private const val KEY_LANGUAGE = "language"
        private const val KEY_THEME = "theme"
        private const val KEY_START_DATE = "start_date"
        private const val KEY_MEDICATIONS = "medications_json"
        private const val KEY_VIBRATION = "vibration_enabled"
        private const val KEY_ACTIVE_TIMER = "active_timer_json"
        private const val PREFIX_DONE = "done_"
        private const val PREFIX_REMINDER_H = "rem_hour_"
        private const val PREFIX_REMINDER_M = "rem_min_"
        private const val PREFIX_REMINDER_EN = "rem_enabled_"
    }

    init {
        if (!prefs.contains(KEY_START_DATE)) {
            prefs.edit().putString(KEY_START_DATE, LocalDate.now().toString()).apply()
        }
        if (!prefs.contains(KEY_MEDICATIONS)) {
            saveMedications(DefaultRegimenCatalog.defaultMedications())
        }
    }

    fun getLanguage(): AppLanguage =
        AppLanguage.fromCode(prefs.getString(KEY_LANGUAGE, AppLanguage.EN.code))

    fun setLanguage(lang: AppLanguage) {
        prefs.edit().putString(KEY_LANGUAGE, lang.code).apply()
    }

    fun getThemePreference(): ThemePreference =
        ThemePreference.fromCode(prefs.getString(KEY_THEME, ThemePreference.SYSTEM.code))

    fun setThemePreference(theme: ThemePreference) {
        prefs.edit().putString(KEY_THEME, theme.code).apply()
    }

    fun isVibrationEnabled(): Boolean = prefs.getBoolean(KEY_VIBRATION, true)

    fun setVibrationEnabled(enabled: Boolean) {
        prefs.edit().putBoolean(KEY_VIBRATION, enabled).apply()
    }

    fun getStartDate(): LocalDate {
        val raw = prefs.getString(KEY_START_DATE, null)
        return try {
            if (raw != null) LocalDate.parse(raw) else LocalDate.now()
        } catch (_: Exception) {
            LocalDate.now()
        }
    }

    fun setStartDate(date: LocalDate) {
        prefs.edit().putString(KEY_START_DATE, date.toString()).apply()
    }

    fun getCurrentProtocolDay(onDate: LocalDate = LocalDate.now()): Int {
        val start = getStartDate()
        val diff = ChronoUnit.DAYS.between(start, onDate).toInt()
        return diff + 1
    }

    fun getMedications(): List<MedicationItem> {
        val raw = prefs.getString(KEY_MEDICATIONS, null)
            ?: return DefaultRegimenCatalog.defaultMedications()
        return try {
            val arr = JSONArray(raw)
            val list = mutableListOf<MedicationItem>()
            for (i in 0 until arr.length()) {
                list.add(MedicationItem.fromJson(arr.getJSONObject(i)))
            }
            if (list.isEmpty()) DefaultRegimenCatalog.defaultMedications() else list
        } catch (_: Exception) {
            DefaultRegimenCatalog.defaultMedications()
        }
    }

    fun saveMedications(meds: List<MedicationItem>) {
        val arr = JSONArray()
        meds.forEach { arr.put(it.toJson()) }
        prefs.edit().putString(KEY_MEDICATIONS, arr.toString()).apply()
    }

    fun addOrUpdateMedication(item: MedicationItem) {
        val current = getMedications().toMutableList()
        val existingIdx = current.indexOfFirst { it.id == item.id }
        if (existingIdx >= 0) {
            current[existingIdx] = item
        } else {
            current.add(item)
        }
        saveMedications(current)
    }

    fun removeMedication(medId: String) {
        val updated = getMedications().filterNot { it.id == medId }
        saveMedications(updated)
    }

    fun resetDefaultMedications() {
        saveMedications(DefaultRegimenCatalog.defaultMedications())
    }

    fun getDailyChecklist(date: LocalDate = LocalDate.now()): List<ChecklistEntry> {
        val dayNum = getCurrentProtocolDay(date)
        val completedSet = getCompletedEntryKeys(date)
        val meds = getMedications()

        val entries = mutableListOf<ChecklistEntry>()
        for (slot in DaySlot.entries) {
            for (med in meds) {
                if (slot in med.slots) {
                    val key = "${med.id}_${slot.id}"
                    val expired = med.maxDays != null && dayNum > med.maxDays
                    entries.add(
                        ChecklistEntry(
                            entryKey = key,
                            medication = med,
                            slot = slot,
                            isCompleted = key in completedSet,
                            currentDay = dayNum.coerceAtLeast(1),
                            isCourseExpired = expired
                        )
                    )
                }
            }
        }
        return entries
    }

    fun getCompletedEntryKeys(date: LocalDate = LocalDate.now()): Set<String> {
        return prefs.getStringSet("$PREFIX_DONE$date", emptySet()) ?: emptySet()
    }

    fun toggleEntryCompletion(entryKey: String, date: LocalDate = LocalDate.now()): Boolean {
        val current = getCompletedEntryKeys(date).toMutableSet()
        val newState = if (entryKey in current) {
            current.remove(entryKey)
            false
        } else {
            current.add(entryKey)
            true
        }
        prefs.edit().putStringSet("$PREFIX_DONE$date", current).apply()
        return newState
    }

    fun markEntryCompleted(entryKey: String, date: LocalDate = LocalDate.now()) {
        val current = getCompletedEntryKeys(date).toMutableSet()
        current.add(entryKey)
        prefs.edit().putStringSet("$PREFIX_DONE$date", current).apply()
    }

    fun clearTodayChecklist(date: LocalDate = LocalDate.now()) {
        prefs.edit().remove("$PREFIX_DONE$date").apply()
    }

    fun getReminderConfig(slot: DaySlot): ReminderConfig {
        val h = prefs.getInt("$PREFIX_REMINDER_H${slot.id}", slot.defaultHour)
        val m = prefs.getInt("$PREFIX_REMINDER_M${slot.id}", slot.defaultMinute)
        val enabled = prefs.getBoolean("$PREFIX_REMINDER_EN${slot.id}", true)
        return ReminderConfig(slot = slot, hour = h, minute = m, enabled = enabled)
    }

    fun getAllReminders(): List<ReminderConfig> =
        DaySlot.entries.map { getReminderConfig(it) }

    fun saveReminderConfig(config: ReminderConfig) {
        prefs.edit()
            .putInt("$PREFIX_REMINDER_H${config.slot.id}", config.hour)
            .putInt("$PREFIX_REMINDER_M${config.slot.id}", config.minute)
            .putBoolean("$PREFIX_REMINDER_EN${config.slot.id}", config.enabled)
            .apply()
    }

    fun saveActiveTimer(timer: ActiveTimerState?) {
        if (timer == null) {
            prefs.edit().remove(KEY_ACTIVE_TIMER).apply()
            return
        }
        val obj = JSONObject().apply {
            put("id", timer.id)
            put("labelEn", timer.labelEn)
            put("labelAr", timer.labelAr)
            put("totalSeconds", timer.totalSeconds)
            put("remainingSeconds", timer.remainingSeconds)
            put("isRunning", timer.isRunning)
            put("isCompleted", timer.isCompleted)
        }
        prefs.edit().putString(KEY_ACTIVE_TIMER, obj.toString()).apply()
    }

    fun getActiveTimer(): ActiveTimerState? {
        val raw = prefs.getString(KEY_ACTIVE_TIMER, null) ?: return null
        return try {
            val obj = JSONObject(raw)
            ActiveTimerState(
                id = obj.optString("id"),
                labelEn = obj.optString("labelEn"),
                labelAr = obj.optString("labelAr"),
                totalSeconds = obj.optInt("totalSeconds"),
                remainingSeconds = obj.optInt("remainingSeconds"),
                isRunning = obj.optBoolean("isRunning"),
                isCompleted = obj.optBoolean("isCompleted")
            )
        } catch (_: Exception) {
            null
        }
    }
}
