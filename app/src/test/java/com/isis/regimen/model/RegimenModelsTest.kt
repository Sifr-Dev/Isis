package com.isis.regimen.model

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RegimenModelsTest {

    @Test
    fun `medication survives a json round trip`() {
        val med = DefaultRegimenCatalog.defaultMedications().first { it.slots.size == 2 }
        val restored = MedicationItem.fromJson(med.toJson())

        assertEquals(med.id, restored.id)
        assertEquals(med.nameEn, restored.nameEn)
        assertEquals(med.nameAr, restored.nameAr)
        assertEquals(med.slots, restored.slots)
        assertEquals(med.maxDays, restored.maxDays)
        assertEquals(med.waitTimerMinutes, restored.waitTimerMinutes)
        assertEquals(med.monograph.indicationsAndUsage, restored.monograph.indicationsAndUsage)
    }

    @Test
    fun `unknown slot ids fall back to morning`() {
        val json = MedicationItem.fromJson(
            org.json.JSONObject(
                """{"id":"x","nameEn":"X","slots":["bogus"]}"""
            )
        )
        assertEquals(listOf(DaySlot.MORNING), json.slots)
    }

    @Test
    fun `missing monograph is replaced with a safe reference`() {
        val med = MedicationItem.fromJson(org.json.JSONObject("""{"id":"x","nameEn":"X"}"""))
        assertEquals("Clinical Reference", med.monograph.sourceAuthority)
    }

    @Test
    fun `display helpers prefer the arabic value only when present`() {
        val med = DefaultRegimenCatalog.defaultMedications().first()
        assertEquals(med.nameEn, med.displayName(AppLanguage.EN))
        assertTrue(med.displayName(AppLanguage.AR).isNotEmpty())

        val noArabic = med.copy(nameAr = "  ")
        assertEquals(noArabic.nameEn, noArabic.displayName(AppLanguage.AR))
    }

    @Test
    fun `enum lookups reject unknown values`() {
        assertEquals(DaySlot.MORNING, DaySlot.fromId("nope"))
        assertEquals(DaySlot.NIGHT, DaySlot.fromId("night"))
        assertEquals(null, DaySlot.fromIdOrNull("nope"))
        assertEquals(TargetZone.OTHER, TargetZone.fromId("nope"))
        assertEquals(AppLanguage.EN, AppLanguage.fromCode("fr"))
        assertEquals(ThemePreference.SYSTEM, ThemePreference.fromCode(null))
    }

    @Test
    fun `default catalog is complete and coherent`() {
        val meds = DefaultRegimenCatalog.defaultMedications()
        assertTrue(meds.size >= 5)
        assertEquals(meds.size, meds.map { it.id }.toSet().size)
        meds.forEach { med ->
            assertTrue("blank English name", med.nameEn.isNotBlank())
            assertTrue("blank Arabic name", med.nameAr.isNotBlank())
            assertTrue("no slots for ${med.id}", med.slots.isNotEmpty())
            assertTrue("no instructions for ${med.id}", med.instructionsEn.isNotBlank())
            assertNotNull(med.monograph)
            med.maxDays?.let { assertTrue("non-positive course length", it > 0) }
            med.waitTimerMinutes?.let { assertTrue("non-positive timer", it > 0) }
        }
    }

    @Test
    fun `courses with a hard stop are all bounded`() {
        val corticosteroid = DefaultRegimenCatalog.defaultMedications()
            .first { it.id == "fusizon_cream" }
        assertEquals(7, corticosteroid.maxDays)
        assertFalse(corticosteroid.safetyNoteEn.isBlank())
    }
}
