package com.isis.regimen.notifications

import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.Instant
import java.time.LocalDateTime
import java.time.ZoneId

class ReminderScheduleTest {

    private val utc: ZoneId = ZoneId.of("UTC")

    private fun instant(text: String): Instant = LocalDateTime.parse(text).atZone(utc).toInstant()

    @Test
    fun `same day when the reminder is still ahead`() {
        val next = ReminderSchedule.nextTrigger(
            now = instant("2025-01-06T07:00:00"),
            zone = utc,
            hour = 8,
            minute = 30
        )
        assertEquals(instant("2025-01-06T08:30:00"), next)
    }

    @Test
    fun `next day when the reminder already passed`() {
        val next = ReminderSchedule.nextTrigger(
            now = instant("2025-01-06T09:00:00"),
            zone = utc,
            hour = 8,
            minute = 30
        )
        assertEquals(instant("2025-01-07T08:30:00"), next)
    }

    @Test
    fun `exact trigger instant rolls to tomorrow`() {
        val next = ReminderSchedule.nextTrigger(
            now = instant("2025-01-06T22:00:00"),
            zone = utc,
            hour = 22,
            minute = 0
        )
        assertEquals(instant("2025-01-07T22:00:00"), next)
    }

    @Test
    fun `spring forward gap shifts to the first valid instant`() {
        val zone = ZoneId.of("America/New_York")
        // 2026-11-17 02:30 does not exist in New York (02:00 -> 03:00).
        val next = ReminderSchedule.nextTrigger(
            now = LocalDateTime.parse("2026-11-17T12:00:00").atZone(zone).toInstant(),
            zone = zone,
            hour = 2,
            minute = 30
        )
        assertEquals(
            LocalDateTime.parse("2026-11-18T02:30:00").atZone(zone).toInstant(),
            next
        )
    }

    @Test
    fun `fall back keeps the wall clock time on the following day`() {
        val zone = ZoneId.of("Europe/Berlin")
        // 2026-11-17 02:30 occurs twice; the schedule must still advance a day.
        val now = LocalDateTime.parse("2026-11-17T12:00:00").atZone(zone).toInstant()
        val next = ReminderSchedule.nextTrigger(now, zone, 2, 30)
        assertEquals(
            LocalDateTime.parse("2026-11-18T02:30:00").atZone(zone).toInstant(),
            next
        )
    }

    @Test
    fun `timezone change re-anchors the reminder to local wall clock`() {
        val now = instant("2025-01-06T05:00:00")
        val tokyo = ReminderSchedule.nextTrigger(now, ZoneId.of("Asia/Tokyo"), 8, 30)
        val utcTrigger = ReminderSchedule.nextTrigger(now, utc, 8, 30)

        // Tokyo is nine hours ahead, so 08:30 Tokyo is 23:30 UTC; at 05:00 UTC
        // that instant has already passed and the next one is a day later.
        assertEquals(instant("2025-01-06T23:30:00"), tokyo)
        assertEquals(instant("2025-01-06T08:30:00"), utcTrigger)
    }

    @Test
    fun `out of range clock values are clamped`() {
        val next = ReminderSchedule.nextTrigger(
            now = instant("2025-01-06T00:00:00"),
            zone = utc,
            hour = 30,
            minute = 90
        )
        assertEquals(instant("2025-01-06T23:59:00"), next)
    }

    @Test
    fun `millisecond helper agrees with the instant helper`() {
        val now = instant("2025-01-06T07:00:00")
        assertEquals(
            ReminderSchedule.nextTrigger(now, utc, 8, 30).toEpochMilli(),
            ReminderSchedule.nextTriggerMillis(now.toEpochMilli(), utc, 8, 30)
        )
    }
}

