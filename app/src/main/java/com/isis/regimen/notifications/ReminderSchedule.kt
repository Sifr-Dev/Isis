package com.isis.regimen.notifications

import java.time.Instant
import java.time.LocalTime
import java.time.ZoneId

/**
 * Computes the next daily alarm time in a specific zone.
 *
 * Uses java.time date arithmetic rather than fixed 24-hour offsets, so daylight
 * saving transitions, timezone changes and month boundaries are handled by the
 * platform rules. A time that does not exist on a spring-forward day is shifted
 * to the first valid instant of that day (for example 02:30 -> 03:30).
 */
object ReminderSchedule {

    fun nextTrigger(
        now: Instant,
        zone: ZoneId,
        hour: Int,
        minute: Int
    ): Instant {
        val time = LocalTime.of(hour.coerceIn(0, 23), minute.coerceIn(0, 59))
        val zonedNow = now.atZone(zone)
        var candidate = zonedNow.toLocalDate().atTime(time).atZone(zone)
        if (!candidate.toInstant().isAfter(now)) {
            candidate = zonedNow.toLocalDate().plusDays(1).atTime(time).atZone(zone)
        }
        return candidate.toInstant()
    }

    fun nextTriggerMillis(
        nowEpochMillis: Long,
        zone: ZoneId,
        hour: Int,
        minute: Int
    ): Long = nextTrigger(Instant.ofEpochMilli(nowEpochMillis), zone, hour, minute).toEpochMilli()
}
