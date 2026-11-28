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
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.isis.regimen.MainActivity
import com.isis.regimen.R
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.model.AppLanguage
import com.isis.regimen.model.DaySlot
import com.isis.regimen.model.ReminderConfig
import java.util.Calendar

object NotificationHelper {

    const val CHANNEL_REMINDERS = "isis_dose_reminders"
    const val CHANNEL_TIMERS = "isis_absorption_timers"
    const val EXTRA_SLOT_ID = "extra_slot_id"

    fun createNotificationChannels(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val reminderChannel = NotificationChannel(
            CHANNEL_REMINDERS,
            "Scheduled Dose Reminders",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Daily reminders for morning, midday, evening, and bedtime medications"
            enableVibration(true)
        }

        val timerChannel = NotificationChannel(
            CHANNEL_TIMERS,
            "Absorption & Wait Timers",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Live countdowns and completion alerts for topical drying windows"
            enableVibration(true)
        }

        manager.createNotificationChannel(reminderChannel)
        manager.createNotificationChannel(timerChannel)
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

    fun scheduleSlotAlarm(context: Context, config: ReminderConfig) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            putExtra(EXTRA_SLOT_ID, config.slot.id)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            config.slot.ordinal + 100,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, config.hour)
            set(Calendar.MINUTE, config.minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    cal.timeInMillis,
                    pendingIntent
                )
            } else {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    cal.timeInMillis,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            alarmManager.set(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pendingIntent)
        }
    }

    fun cancelSlotAlarm(context: Context, slot: DaySlot) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, ReminderReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            slot.ordinal + 100,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pendingIntent)
    }

    fun showSlotReminderNotification(context: Context, slot: DaySlot) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }

        val repo = RegimenRepository(context)
        val lang = repo.getLanguage()
        val entries = repo.getDailyChecklist().filter { it.slot == slot && !it.isCourseExpired && !it.isCompleted }
        if (entries.isEmpty()) return

        val title = if (lang == AppLanguage.AR) {
            "إيزيس • موعد جرعات ${slot.titleAr}"
        } else {
            "Isis • ${slot.titleEn} Regimen Due"
        }

        val summary = entries.joinToString(" • ") { it.medication.displayName(lang) }

        val openIntent = PendingIntent.getActivity(
            context,
            slot.ordinal + 200,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val completeSlotIntent = PendingIntent.getBroadcast(
            context,
            slot.ordinal + 300,
            Intent(context, ActionReceiver::class.java).apply {
                action = ActionReceiver.ACTION_COMPLETE_SLOT
                putExtra(EXTRA_SLOT_ID, slot.id)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val actionLabel = if (lang == AppLanguage.AR) "تحديد الكل كمكتمل" else "Mark Slot Done"

        val notification = NotificationCompat.Builder(context, CHANNEL_REMINDERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(title)
            .setContentText(summary)
            .setStyle(NotificationCompat.BigTextStyle().bigText(summary))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(openIntent)
            .addAction(0, actionLabel, completeSlotIntent)
            .build()

        NotificationManagerCompat.from(context).notify(slot.ordinal + 500, notification)
    }

    fun showTestNotification(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val repo = RegimenRepository(context)
        val lang = repo.getLanguage()
        val title = if (lang == AppLanguage.AR) "إيزيس • التنبيهات تعمل بنجاح" else "Isis • Push Alerts Active"
        val body = if (lang == AppLanguage.AR) {
            "ستصلك تنبيهات الجرعات ومؤقتات الامتصاص في مواعيدها المحددة."
        } else {
            "Scheduled dose reminders and absorption countdown alerts are active."
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_REMINDERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .build()

        NotificationManagerCompat.from(context).notify(999, notification)
    }
}
