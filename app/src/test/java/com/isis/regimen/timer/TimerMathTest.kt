package com.isis.regimen.timer

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TimerMathTest {

    private val second = 1_000L
    private val minute = 60 * second

    @Test
    fun `durations are clamped to the supported range`() {
        assertEquals(TimerMath.MIN_DURATION_SECONDS, TimerMath.sanitizeDuration(0))
        assertEquals(TimerMath.MIN_DURATION_SECONDS, TimerMath.sanitizeDuration(-90))
        assertEquals(45 * 60, TimerMath.sanitizeDuration(45 * 60))
        assertEquals(TimerMath.MAX_DURATION_SECONDS, TimerMath.sanitizeDuration(Int.MAX_VALUE))
    }

    @Test
    fun `end time is anchored to now plus duration`() {
        val now = 1_800_000_000_000L
        assertEquals(now + 30 * minute, TimerMath.endTimeFromNow(now, 30 * 60))
    }

    @Test
    fun `remaining seconds rounds up partial seconds`() {
        val end = 1_000_000L
        assertEquals(3, TimerMath.remainingSecondsAt(end, 1_000_000L - 2_001L))
        assertEquals(0, TimerMath.remainingSecondsAt(end, end))
        assertEquals(0, TimerMath.remainingSecondsAt(end, end + 5_000L))
    }

    @Test
    fun `resume rebuilds a deadline from the paused remainder`() {
        val now = 5_000L
        assertEquals(now + 12 * second, TimerMath.resumedEndTime(now, 12))
        assertEquals(now, TimerMath.resumedEndTime(now, -3))
    }

    @Test
    fun `extending adds time from the later of deadline and now`() {
        val end = 100_000L
        assertEquals(end + minute, TimerMath.extendedEndTime(end, 50_000L, 60))
        // Past the deadline, the extension starts counting from now.
        assertEquals(200_000L + minute, TimerMath.extendedEndTime(end, 200_000L, 60))
        assertEquals(end, TimerMath.extendedEndTime(end, 50_000L, 0))
    }

    @Test
    fun `progress is bounded`() {
        assertEquals(0f, TimerMath.progress(600, 600), 0.0001f)
        assertEquals(0.5f, TimerMath.progress(600, 300), 0.0001f)
        assertEquals(1f, TimerMath.progress(600, 0), 0.0001f)
        assertEquals(1f, TimerMath.progress(600, -50), 0.0001f)
        assertEquals(1f, TimerMath.progress(0, 0), 0.0001f)
    }

    @Test
    fun `format switches to hours only when needed`() {
        assertEquals("09:05", TimerMath.formatSeconds(9 * 60 + 5))
        assertEquals("00:00", TimerMath.formatSeconds(-1))
        assertEquals("1:00:00", TimerMath.formatSeconds(3600))
        assertEquals("2:03:04", TimerMath.formatSeconds(2 * 3600 + 3 * 60 + 4))
    }

    @Test
    fun `format is locale independent`() {
        val previous = java.util.Locale.getDefault()
        try {
            java.util.Locale.setDefault(java.util.Locale.forLanguageTag("ar-EG"))
            assertEquals("05:07", TimerMath.formatSeconds(5 * 60 + 7))
        } finally {
            java.util.Locale.setDefault(previous)
        }
    }

    @Test
    fun `countdown never reports more than the total`() {
        val end = 10 * minute
        val remaining = TimerMath.remainingSecondsAt(end, 0L)
        assertTrue(TimerMath.progress(600, remaining) in 0f..1f)
    }
}
