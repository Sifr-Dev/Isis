package com.isis.regimen.timer

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import com.isis.regimen.notifications.NotificationHelper

/**
 * Backup alarm for the foreground countdown. The service ticks from a wall-clock
 * deadline; this alarm wakes the device if the process was frozen in doze so the
 * completion alert still fires close to the deadline.
 */
object TimerAlarmScheduler {

    private const val REQUEST_CODE = 720

    fun schedule(context: Context, endEpochMillis: Long) {
        if (endEpochMillis <= System.currentTimeMillis()) return
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = PendingIntent.getForegroundService(
            context,
            REQUEST_CODE,
            Intent(context, AbsorptionTimerService::class.java).apply {
                action = AbsorptionTimerService.ACTION_ALARM_FIRED
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        try {
            if (NotificationHelper.canScheduleExactAlarms(context)) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    endEpochMillis,
                    pendingIntent
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    endEpochMillis,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            alarmManager.set(AlarmManager.RTC_WAKEUP, endEpochMillis, pendingIntent)
        }
    }

    fun cancel(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = PendingIntent.getForegroundService(
            context,
            REQUEST_CODE,
            Intent(context, AbsorptionTimerService::class.java).apply {
                action = AbsorptionTimerService.ACTION_ALARM_FIRED
            },
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        ) ?: return
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
    }
}
