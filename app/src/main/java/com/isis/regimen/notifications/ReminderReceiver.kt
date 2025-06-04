package com.isis.regimen.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.model.DaySlot

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val slot = DaySlot.fromIdOrNull(intent.getStringExtra(NotificationHelper.EXTRA_SLOT_ID))
            ?: return

        NotificationHelper.showSlotReminderNotification(context, slot)

        // Re-arm the next day's occurrence. Alarms are one-shot so a reboot,
        // timezone change or force-stop cannot silently leave a stale schedule.
        val repo = RegimenRepository(context)
        val config = repo.getReminderConfig(slot)
        if (config.enabled) {
            NotificationHelper.scheduleSlotAlarm(context, config)
        }
    }
}
