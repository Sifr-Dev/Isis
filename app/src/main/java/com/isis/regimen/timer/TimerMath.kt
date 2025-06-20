package com.isis.regimen.timer

import java.util.Locale
import kotlin.math.max

/**
 * Pure countdown arithmetic. Timers are anchored to a wall-clock deadline so
 * ticks, delayed coroutines, doze and process restarts cannot make the
 * countdown drift.
 */
object TimerMath {

    const val MIN_DURATION_SECONDS = 10
    const val MAX_DURATION_SECONDS = 24 * 60 * 60

    fun sanitizeDuration(seconds: Int): Int =
        seconds.coerceIn(MIN_DURATION_SECONDS, MAX_DURATION_SECONDS)

    fun endTimeFromNow(nowEpochMillis: Long, durationSeconds: Int): Long =
        nowEpochMillis + sanitizeDuration(durationSeconds) * 1000L

    /** Rounded up so the final sub-second still displays as one second. */
    fun remainingSecondsAt(endEpochMillis: Long, nowEpochMillis: Long): Int {
        val delta = endEpochMillis - nowEpochMillis
        if (delta <= 0L) return 0
        return ((delta + 999L) / 1000L).coerceAtMost(Int.MAX_VALUE.toLong()).toInt()
    }

    fun resumedEndTime(nowEpochMillis: Long, remainingSeconds: Int): Long =
        nowEpochMillis + remainingSeconds.coerceAtLeast(0) * 1000L

    fun extendedEndTime(endEpochMillis: Long, nowEpochMillis: Long, extraSeconds: Int): Long =
        max(endEpochMillis, nowEpochMillis) + extraSeconds.coerceAtLeast(0) * 1000L

    fun progress(totalSeconds: Int, remainingSeconds: Int): Float {
        if (totalSeconds <= 0) return 1f
        val elapsed = totalSeconds - remainingSeconds.coerceIn(0, totalSeconds)
        return (elapsed.toFloat() / totalSeconds.toFloat()).coerceIn(0f, 1f)
    }

    fun formatSeconds(seconds: Int): String {
        val safe = seconds.coerceAtLeast(0)
        val hours = safe / 3600
        val minutes = (safe % 3600) / 60
        val secs = safe % 60
        // Locale.US keeps the countdown in Latin digits with a colon separator,
        // matching the monospaced tabular-numeral typography in every language.
        return if (hours > 0) {
            String.format(Locale.US, "%d:%02d:%02d", hours, minutes, secs)
        } else {
            String.format(Locale.US, "%02d:%02d", minutes, secs)
        }
    }
}
