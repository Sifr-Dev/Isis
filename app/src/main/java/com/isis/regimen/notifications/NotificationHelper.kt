package com.isis.regimen.notifications

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import androidx.core.net.toUri
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.isis.regimen.MainActivity
import com.isis.regimen.R
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.model.DaySlot
import com.isis.regimen.model.ReminderConfig
import java.time.ZoneId

object NotificationHelper {

    const val CHANNEL_REMINDERS = "isis_dose_reminders"
    const val CHANNEL_TIMERS = "isis_absorption_timers"
    const val CHANNEL_TIMER_ALERTS = "isis_timer_alerts"
    const val EXTRA_SLOT_ID = "extra_slot_id"

    private const val REQUEST_ALARM_BASE = 100
    private const val REQUEST_OPEN_BASE = 200
    private const val REQUEST_ACTION_BASE = 300
    private const val NOTIFICATION_REMINDER_BASE = 500
    private const val NOTIFICATION_TEST = 999

    fun createNotificationChannels(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val reminderChannel = NotificationChannel(
            CHANNEL_REMINDERS,
            context.getString(R.string.channel_reminders_name),
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = context.getString(R.string.channel_reminders_description)
            enableVibration(true)
        }

        // Ongoing countdown: silent and low priority. Completion alerts use a
        // separate high-importance channel so a user can mute one without losing
        // the other.
        val ongoingChannel = NotificationChannel(
            CHANNEL_TIMERS,
            context.getString(R.string.channel_timers_name),
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = context.getString(R.string.channel_timers_description)
            setShowBadge(false)
        }

        val alertChannel = NotificationChannel(
            CHANNEL_TIMER_ALERTS,
            context.getString(R.string.channel_timer_alerts_name),
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = context.getString(R.string.channel_timer_alerts_description)
            enableVibration(true)
        }

        manager.createNotificationChannel(reminderChannel)
        manager.createNotificationChannel(ongoingChannel)
        manager.createNotificationChannel(alertChannel)
    }

    fun canPostNotifications(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        return NotificationManagerCompat.from(context).areNotificationsEnabled()
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return manager.canScheduleExactAlarms()
    }

    /** Settings screen where the user can grant exact-alarm access on Android 12+. */
    fun exactAlarmSettingsIntent(context: Context): Intent? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        return Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
            data = "package:${context.packageName}".toUri()
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
    }

    /** App notification settings, used when the user has muted the app entirely. */
    fun notificationSettingsIntent(context: Context): Intent =
        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
            putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

    /**
     * Channel vibration is fixed at creation time, so the user preference has to
     * be pushed back into the channel when it changes.
     */
    fun applyVibrationPreference(context: Context, enabled: Boolean) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        listOf(CHANNEL_REMINDERS, CHANNEL_TIMER_ALERTS).forEach { id ->
            val channel = manager.getNotificationChannel(id) ?: return@forEach
            channel.enableVibration(enabled)
            manager.createNotificationChannel(channel)
        }
    }

    fun scheduleAllEnabledReminders(context: Context, repo: RegimenRepository) {
        repo.getAllReminders().forEach { config ->
            if (config.enabled) {
                scheduleSlotAlarm(context, config)
            } else {
                cancelSlotAlarm(context, config.slot)
            }
        }
    }

    /**
     * Schedules the next occurrence of a daily reminder and returns its trigger
     * time. Falls back to an inexact, doze-friendly alarm when exact-alarm
     * access is unavailable.
     */
    fun scheduleSlotAlarm(context: Context, config: ReminderConfig): Long {
        val normalized = config.normalized()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            REQUEST_ALARM_BASE + normalized.slot.ordinal,
            Intent(context, ReminderReceiver::class.java).apply {
                putExtra(EXTRA_SLOT_ID, normalized.slot.id)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val triggerAt = ReminderSchedule.nextTriggerMillis(
            nowEpochMillis = System.currentTimeMillis(),
            zone = ZoneId.systemDefault(),
            hour = normalized.hour,
            minute = normalized.minute
        )

        try {
            if (canScheduleExactAlarms(context)) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
        }
        return triggerAt
    }

    /** Next trigger time for a slot, or null when the reminder is disabled. */
    fun nextReminderAt(config: ReminderConfig, nowEpochMillis: Long = System.currentTimeMillis()): Long? {
        if (!config.enabled) return null
        val normalized = config.normalized()
        return ReminderSchedule.nextTriggerMillis(
            nowEpochMillis = nowEpochMillis,
            zone = ZoneId.systemDefault(),
            hour = normalized.hour,
            minute = normalized.minute
        )
    }

    fun cancelSlotAlarm(context: Context, slot: DaySlot) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            REQUEST_ALARM_BASE + slot.ordinal,
            Intent(context, ReminderReceiver::class.java),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        ) ?: return
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
    }

    /** Returns true when a notification was actually posted. */
    fun showSlotReminderNotification(context: Context, slot: DaySlot): Boolean {
        val repo = RegimenRepository(context)
        val language = repo.getLanguage()
        val entries = repo.getDailyChecklist()
            .filter { it.slot == slot && !it.isCourseExpired && !it.isCompleted }
        val content = ReminderContent.forSlot(
            slot = slot,
            language = language,
            medicationNames = entries.map { it.medication.displayName(language) }
        ) ?: return false
        if (!canPostNotifications(context)) return false

        val openIntent = PendingIntent.getActivity(
            context,
            REQUEST_OPEN_BASE + slot.ordinal,
            Intent(context, MainActivity::class.java).apply {
                putExtra(EXTRA_SLOT_ID, slot.id)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val completeSlotIntent = PendingIntent.getBroadcast(
            context,
            REQUEST_ACTION_BASE + slot.ordinal,
            Intent(context, ActionReceiver::class.java).apply {
                action = ActionReceiver.ACTION_COMPLETE_SLOT
                putExtra(EXTRA_SLOT_ID, slot.id)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(context, CHANNEL_REMINDERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(content.title)
            .setContentText(content.body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(content.body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
            .setContentIntent(openIntent)
            .addAction(0, content.actionLabel, completeSlotIntent)
            .build()

        return try {
            NotificationManagerCompat.from(context)
                .notify(NOTIFICATION_REMINDER_BASE + slot.ordinal, notification)
            true
        } catch (_: SecurityException) {
            false
        }
    }

    fun showTestNotification(context: Context): Boolean {
        if (!canPostNotifications(context)) return false
        val repo = RegimenRepository(context)
        val language = repo.getLanguage()
        val title = if (language == com.isis.regimen.model.AppLanguage.AR) {
            "إيزيس • التنبيهات تعمل بنجاح"
        } else {
            "Isis • Notifications Active"
        }
        val body = if (language == com.isis.regimen.model.AppLanguage.AR) {
            "ستصلك تنبيهات الجرعات ومؤقتات الامتصاص في مواعيدها المحددة."
        } else {
            "Scheduled dose reminders and absorption countdown alerts are active."
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_REMINDERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
            .setContentIntent(
                PendingIntent.getActivity(
                    context,
                    REQUEST_OPEN_BASE + 90,
                    Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            .build()

        return try {
            NotificationManagerCompat.from(context).notify(NOTIFICATION_TEST, notification)
            true
        } catch (_: SecurityException) {
            false
        }
    }
}
