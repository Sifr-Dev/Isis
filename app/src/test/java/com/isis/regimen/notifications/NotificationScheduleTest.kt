package com.isis.regimen.notifications

import com.isis.regimen.model.DaySlot
import com.isis.regimen.model.ReminderConfig
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.time.ZoneId

class NotificationScheduleTest {

    private val now = 1_800_000_000_000L

    @Test
    fun `disabled reminders are never armed`() {
        val config = ReminderConfig(DaySlot.MORNING, 8, 30, enabled = false)
        assertNull(NotificationHelper.nextReminderAt(config, now))
    }

    @Test
    fun `enabled reminder uses the next local wall clock occurrence`() {
        val config = ReminderConfig(DaySlot.MORNING, 8, 30, enabled = true)
        val expected = ReminderSchedule.nextTriggerMillis(
            nowEpochMillis = now,
            zone = ZoneId.systemDefault(),
            hour = 8,
            minute = 30
        )

        assertEquals(expected, NotificationHelper.nextReminderAt(config, now))
    }

    @Test
    fun `out of range reminder times are normalised before arming`() {
        val config = ReminderConfig(DaySlot.EVENING, 99, -5, enabled = true)
        val expected = ReminderSchedule.nextTriggerMillis(
            nowEpochMillis = now,
            zone = ZoneId.systemDefault(),
            hour = 23,
            minute = 0
        )

        assertEquals(expected, NotificationHelper.nextReminderAt(config, now))
    }
}
