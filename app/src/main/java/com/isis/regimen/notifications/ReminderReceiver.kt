package com.isis.regimen.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.model.DaySlot

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val slotId = intent.getStringExtra(NotificationHelper.EXTRA_SLOT_ID) ?: return
        val slot = DaySlot.fromId(slotId)

        NotificationHelper.showSlotReminderNotification(context, slot)

        val repo = RegimenRepository(context)
        val config = repo.getReminderConfig(slot)
        if (config.enabled) {
            NotificationHelper.scheduleSlotAlarm(context, config)
        }
    }
}
