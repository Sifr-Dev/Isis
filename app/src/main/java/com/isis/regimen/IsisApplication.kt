package com.isis.regimen

import android.app.Application
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.notifications.NotificationHelper

class IsisApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        NotificationHelper.createNotificationChannels(this)
        val repo = RegimenRepository(this)
        NotificationHelper.applyVibrationPreference(this, repo.isVibrationEnabled())
        NotificationHelper.scheduleAllEnabledReminders(this, repo)
    }
}
