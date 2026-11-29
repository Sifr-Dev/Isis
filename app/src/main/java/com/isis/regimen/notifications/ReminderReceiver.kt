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

        val repo = RegimenRepository(context)
        val config = repo.getReminderConfig(slot)

        // A disabled slot can still have a stale alarm in flight (for example
        // when the toggle was switched off while the device was off). Respect
        // the current preference and do not notify.
        if (!config.enabled) return

        NotificationHelper.showSlotReminderNotification(context, slot)

        // Re-arm the next day's occurrence. Alarms are one-shot so a reboot,
        // timezone change or force-stop cannot silently leave a stale schedule.
        NotificationHelper.scheduleSlotAlarm(context, config)
    }
}
