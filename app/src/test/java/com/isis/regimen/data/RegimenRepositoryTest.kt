package com.isis.regimen.data

import com.isis.regimen.model.AppLanguage
import com.isis.regimen.model.DaySlot
import com.isis.regimen.model.MedicationItem
import com.isis.regimen.model.ReminderConfig
import com.isis.regimen.model.TargetZone
import com.isis.regimen.model.ActiveTimerState
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class RegimenRepositoryTest {

    private val today: LocalDate = LocalDate.of(2026, 11, 29)
    private lateinit var store: InMemoryKeyValueStore
    private lateinit var repository: RegimenRepository

    private fun newRepository(seedDefaults: Boolean = true): RegimenRepository {
        store = InMemoryKeyValueStore()
        repository = RegimenRepository(store, { today }, seedDefaults)
        return repository
    }

    private fun customMedication(
        id: String = "user_1",
        nameEn: String = "Test Drug",
        slots: List<DaySlot> = listOf(DaySlot.MORNING),
        maxDays: Int? = null
    ): MedicationItem = MedicationItem(
        id = id,
        nameEn = nameEn,
        nameAr = "دواء تجريبي",
        genericName = "test",
        doseLabelEn = "1 tablet",
        doseLabelAr = "قرص",
        targetZone = TargetZone.ORAL,
        slots = slots,
        instructionsEn = "Take as directed.",
        instructionsAr = "حسب الإرشادات.",
        maxDays = maxDays,
        monograph = com.isis.regimen.model.DrugMonograph(sourceAuthority = "Test")
    )

    @Test
    fun `fresh repository seeds start date and default catalog exactly once`() {
        newRepository()
        assertEquals(today.toString(), store.getString("start_date", null))
        val seeded = repository.getMedications()
        assertTrue(seeded.isNotEmpty())

        // Deleting every medication must not silently resurrect the defaults.
        repository.saveMedications(emptyList())
        assertTrue(repository.getMedications().isEmpty())
        assertEquals("[]", store.getString("medications_json", null))
    }

    @Test
    fun `medications round trip through storage`() {
        newRepository()
        val med = customMedication(slots = listOf(DaySlot.MORNING, DaySlot.NIGHT))
        repository.addOrUpdateMedication(med)

        val reloaded = RegimenRepository(store, { today }, seedDefaults = false).getMedications()
        val stored = reloaded.first { it.id == "user_1" }
        assertEquals("Test Drug", stored.nameEn)
        assertEquals(listOf(DaySlot.MORNING, DaySlot.NIGHT), stored.slots)
    }

    @Test
    fun `corrupt medication rows are skipped instead of discarding the regimen`() {
        newRepository()
        repository.saveMedications(emptyList())
        repository.addOrUpdateMedication(customMedication(id = "user_1"))
        val raw = store.getString("medications_json", null)!!.trimEnd(']')
        store.putString("medications_json", "$raw,{\"nameEn\":\"No id\"},{\"id\":\"user_2\",\"nameEn\":\"Kept\"}]")

        val meds = repository.getMedications()
        assertEquals(listOf("user_1", "user_2"), meds.map { it.id })
    }

    @Test
    fun `adding the same drug twice updates the existing entry`() {
        newRepository()
        repository.saveMedications(emptyList())
        repository.addOrUpdateMedication(customMedication(id = "user_1", nameEn = "Panadol"))
        repository.addOrUpdateMedication(customMedication(id = "user_9", nameEn = "  PANADOL "))

        val meds = repository.getMedications()
        assertEquals(1, meds.size)
        assertEquals("user_1", meds.single().id)
    }

    @Test
    fun `protocol day is one based and clamps to day one before the start date`() {
        newRepository()
        repository.setStartDate(LocalDate.of(2026, 11, 25))

        assertEquals(5, repository.getCurrentProtocolDay(LocalDate.of(2026, 11, 29)))
        assertEquals(1, repository.getCurrentProtocolDay(LocalDate.of(2026, 11, 25)))
        assertEquals(1, repository.getCurrentProtocolDay(LocalDate.of(2026, 11, 20)))
    }

    @Test
    fun `checklist reflects slots completion and course expiry`() {
        newRepository()
        repository.saveMedications(
            listOf(
                customMedication(id = "a", nameEn = "A", slots = listOf(DaySlot.MORNING), maxDays = 3),
                customMedication(id = "b", nameEn = "B", slots = listOf(DaySlot.NIGHT))
            )
        )
        repository.setStartDate(today)

        val entries = repository.getDailyChecklist(today)
        assertEquals(2, entries.size)
        assertFalse(entries.first { it.medication.id == "a" }.isCourseExpired)

        val key = repository.entryKey("a", DaySlot.MORNING)
        assertTrue(repository.toggleEntryCompletion(key, today))
        assertTrue(repository.getDailyChecklist(today).first { it.entryKey == key }.isCompleted)
        assertFalse(repository.toggleEntryCompletion(key, today))

        val expired = repository.getDailyChecklist(today.plusDays(3))
        assertTrue(expired.first { it.medication.id == "a" }.isCourseExpired)
    }

    @Test
    fun `completion state is per day`() {
        newRepository()
        repository.saveMedications(listOf(customMedication(id = "a")))
        repository.markEntryCompleted(repository.entryKey("a", DaySlot.MORNING), today)

        assertTrue(repository.getCompletedEntryKeys(today).isNotEmpty())
        assertTrue(repository.getCompletedEntryKeys(today.plusDays(1)).isEmpty())
    }

    @Test
    fun `mark slot completed only completes active doses for that slot`() {
        newRepository()
        repository.saveMedications(
            listOf(
                customMedication(id = "a", nameEn = "A", slots = listOf(DaySlot.MORNING)),
                customMedication(id = "b", nameEn = "B", slots = listOf(DaySlot.MORNING, DaySlot.NIGHT)),
                customMedication(id = "c", nameEn = "C", slots = listOf(DaySlot.MORNING), maxDays = 1)
            )
        )
        repository.setStartDate(today.minusDays(2))

        val completed = repository.markSlotCompleted(DaySlot.MORNING, today)
        // "c" is past its one-day course and must not be marked complete.
        assertEquals(setOf("a_morning", "b_morning"), completed)
        assertTrue(repository.markSlotCompleted(DaySlot.MORNING, today).isEmpty())
    }

    @Test
    fun `reset today clears only the current day`() {
        newRepository()
        repository.saveMedications(listOf(customMedication(id = "a")))
        val key = repository.entryKey("a", DaySlot.MORNING)
        repository.markEntryCompleted(key, today.minusDays(1))
        repository.markEntryCompleted(key, today)

        repository.clearTodayChecklist(today)

        assertTrue(repository.getCompletedEntryKeys(today).isEmpty())
        assertEquals(setOf(key), repository.getCompletedEntryKeys(today.minusDays(1)))
    }

    @Test
    fun `completion history is pruned beyond the retention window`() {
        newRepository()
        repository.saveMedications(listOf(customMedication(id = "a")))
        val key = repository.entryKey("a", DaySlot.MORNING)
        repository.markEntryCompleted(key, today.minusDays(RegimenRepository.COMPLETION_HISTORY_DAYS + 5))
        repository.markEntryCompleted(key, today.minusDays(1))

        repository.pruneCompletionHistory(today)

        assertTrue(repository.getCompletedEntryKeys(today.minusDays(RegimenRepository.COMPLETION_HISTORY_DAYS + 5)).isEmpty())
        assertEquals(setOf(key), repository.getCompletedEntryKeys(today.minusDays(1)))
    }

    @Test
    fun `reminder config normalizes out of range times and defaults`() {
        newRepository()
        assertEquals(
            ReminderConfig(DaySlot.MIDDAY, 14, 0, true),
            repository.getReminderConfig(DaySlot.MIDDAY)
        )

        repository.saveReminderConfig(ReminderConfig(DaySlot.MORNING, 25, -4, false))
        val stored = repository.getReminderConfig(DaySlot.MORNING)
        assertEquals(23, stored.hour)
        assertEquals(0, stored.minute)
        assertFalse(stored.enabled)

        // Corrupt persisted values must not crash or escape the clock range.
        store.putInt("rem_hour_evening", 99)
        store.putInt("rem_min_evening", 99)
        val repaired = repository.getReminderConfig(DaySlot.EVENING)
        assertEquals(23, repaired.hour)
        assertEquals(59, repaired.minute)
    }

    @Test
    fun `active timer persists its wall clock deadline`() {
        newRepository()
        val timer = ActiveTimerState(
            id = "custom",
            labelEn = "Wait",
            labelAr = "انتظار",
            totalSeconds = 600,
            remainingSeconds = 420,
            endEpochMillis = 1_800_000_000_000L,
            isRunning = true,
            isCompleted = false
        )
        repository.saveActiveTimer(timer)

        val reloaded = RegimenRepository(store, { today }, seedDefaults = false).getActiveTimer()
        assertNotNull(reloaded)
        assertEquals(420, reloaded!!.remainingSeconds)
        assertEquals(1_800_000_000_000L, reloaded.endEpochMillis)

        repository.saveActiveTimer(null)
        assertNull(repository.getActiveTimer())
    }

    @Test
    fun `malformed active timer returns null rather than crashing`() {
        newRepository()
        store.putString("active_timer_json", "{not json")
        assertNull(repository.getActiveTimer())
    }

    @Test
    fun `a fresh install has not accepted the medical notice`() {
        newRepository()
        assertFalse(repository.hasAcceptedDisclaimer())
    }

    @Test
    fun `reminder edits persist enabled state and time`() {
        newRepository()
        repository.saveReminderConfig(ReminderConfig(DaySlot.NIGHT, 21, 15, enabled = false))

        val stored = repository.getReminderConfig(DaySlot.NIGHT)
        assertEquals(21, stored.hour)
        assertEquals(15, stored.minute)
        assertFalse(stored.enabled)
    }

    @Test
    fun `language theme vibration and disclaimer preferences persist`() {
        newRepository()
        repository.setLanguage(AppLanguage.AR)
        repository.setThemePreference(com.isis.regimen.model.ThemePreference.DARK)
        repository.setVibrationEnabled(false)
        repository.setDisclaimerAccepted(true)

        val reloaded = RegimenRepository(store, { today }, seedDefaults = false)
        assertEquals(AppLanguage.AR, reloaded.getLanguage())
        assertEquals(com.isis.regimen.model.ThemePreference.DARK, reloaded.getThemePreference())
        assertFalse(reloaded.isVibrationEnabled())
        assertTrue(reloaded.hasAcceptedDisclaimer())
    }

    @Test
    fun `invalid persisted start date falls back to today`() {
        newRepository()
        store.putString("start_date", "not-a-date")
        assertEquals(today, repository.getStartDate())
    }

    @Test
    fun `unknown language code falls back to english`() {
        newRepository()
        store.putString("language", "zz")
        assertEquals(AppLanguage.EN, repository.getLanguage())
    }
}
