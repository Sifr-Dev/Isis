package com.isis.regimen.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationManagerCompat
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.model.DaySlot

class ActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_COMPLETE_SLOT = "com.isis.regimen.ACTION_COMPLETE_SLOT"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_COMPLETE_SLOT) return
        val slot = DaySlot.fromIdOrNull(intent.getStringExtra(NotificationHelper.EXTRA_SLOT_ID))
            ?: return
        RegimenRepository(context).markSlotCompleted(slot)
        NotificationManagerCompat.from(context).cancel(500 + slot.ordinal)
    }
}
