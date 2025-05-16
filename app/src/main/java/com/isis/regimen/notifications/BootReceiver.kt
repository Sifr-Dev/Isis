package com.isis.regimen.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.isis.regimen.data.RegimenRepository

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_TIME_SET ||
            action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            NotificationHelper.createNotificationChannels(context)
            val repo = RegimenRepository(context)
            NotificationHelper.scheduleAllEnabledReminders(context, repo)
        }
    }
}
