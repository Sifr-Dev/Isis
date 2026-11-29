package com.isis.regimen.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.isis.regimen.data.RegimenRepository

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                NotificationHelper.createNotificationChannels(context)
                NotificationHelper.scheduleAllEnabledReminders(
                    context,
                    RegimenRepository(context)
                )
            }
        }
    }
}
