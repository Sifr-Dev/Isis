package com.isis.regimen.notifications

import com.isis.regimen.model.AppLanguage
import com.isis.regimen.model.DaySlot
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ReminderContentTest {

    @Test
    fun `english reminder names the slot and the doses`() {
        val content = ReminderContent.forSlot(
            slot = DaySlot.MORNING,
            language = AppLanguage.EN,
            medicationNames = listOf("Performa", "Gapzy")
        )
        assertNotNull(content)
        assertTrue(content!!.title.contains("Morning"))
        assertEquals("Performa • Gapzy", content.body)
        assertEquals("Mark Slot Done", content.actionLabel)
    }

    @Test
    fun `arabic reminder is fully arabic`() {
        val content = ReminderContent.forSlot(
            slot = DaySlot.NIGHT,
            language = AppLanguage.AR,
            medicationNames = listOf("مارفل")
        )
        assertNotNull(content)
        assertTrue(content!!.title.contains("قبل النوم"))
        assertEquals("مارفل", content.body)
        assertEquals("تحديد الكل كمكتمل", content.actionLabel)
    }

    @Test
    fun `no reminder is produced when every dose is done`() {
        assertNull(ReminderContent.forSlot(DaySlot.MIDDAY, AppLanguage.EN, emptyList()))
        assertNull(ReminderContent.forSlot(DaySlot.MIDDAY, AppLanguage.EN, listOf("  ", "")))
    }

    @Test
    fun `long dose lists are truncated with a remainder count`() {
        val content = ReminderContent.forSlot(
            slot = DaySlot.EVENING,
            language = AppLanguage.EN,
            medicationNames = listOf("A", "B", "C", "D", "E", "F")
        )
        assertNotNull(content)
        assertEquals("A • B • C • D +2", content!!.body)
        assertFalse(content.body.contains("E"))
    }

    @Test
    fun `blank names are dropped before counting`() {
        val content = ReminderContent.forSlot(
            slot = DaySlot.EVENING,
            language = AppLanguage.EN,
            medicationNames = listOf("A", " ", "B")
        )
        assertEquals("A • B", content!!.body)
    }
}
