package com.isis.regimen.timer

import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.isis.regimen.MainActivity
import com.isis.regimen.R
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.model.ActiveTimerState
import com.isis.regimen.model.AppLanguage
import com.isis.regimen.notifications.NotificationHelper
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

class AbsorptionTimerService : Service() {

    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var tickerJob: Job? = null
    private lateinit var repository: RegimenRepository

    companion object {
        const val ACTION_START = "com.isis.regimen.timer.START"
        const val ACTION_PAUSE_RESUME = "com.isis.regimen.timer.PAUSE_RESUME"
        const val ACTION_ADD_MINUTE = "com.isis.regimen.timer.ADD_MINUTE"
        const val ACTION_STOP = "com.isis.regimen.timer.STOP"

        const val EXTRA_ID = "timer_id"
        const val EXTRA_LABEL_EN = "timer_label_en"
        const val EXTRA_LABEL_AR = "timer_label_ar"
        const val EXTRA_SECONDS = "timer_seconds"

        private const val ONGOING_NOTIF_ID = 701
        private const val DONE_NOTIF_ID = 702

        private val _timerFlow = MutableStateFlow<ActiveTimerState?>(null)
        val timerFlow: StateFlow<ActiveTimerState?> = _timerFlow.asStateFlow()

        fun formatSeconds(sec: Int): String {
            val safe = sec.coerceAtLeast(0)
            val m = safe / 60
            val s = safe % 60
            return "%02d:%02d".format(m, s)
        }

        fun syncFromStorage(context: Context) {
            if (_timerFlow.value == null) {
                _timerFlow.value = RegimenRepository(context).getActiveTimer()
            }
        }

        fun startTimer(
            context: Context,
            id: String,
            labelEn: String,
            labelAr: String,
            durationMinutes: Int
        ) {
            val intent = Intent(context, AbsorptionTimerService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_ID, id)
                putExtra(EXTRA_LABEL_EN, labelEn)
                putExtra(EXTRA_LABEL_AR, labelAr)
                putExtra(EXTRA_SECONDS, durationMinutes * 60)
            }
            context.startForegroundService(intent)
        }

        fun sendCommand(context: Context, action: String) {
            val intent = Intent(context, AbsorptionTimerService::class.java).apply {
                this.action = action
            }
            context.startService(intent)
        }
    }

    override fun onCreate() {
        super.onCreate()
        repository = RegimenRepository(this)
        NotificationHelper.createNotificationChannels(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                val id = intent.getStringExtra(EXTRA_ID) ?: "custom"
                val labelEn = intent.getStringExtra(EXTRA_LABEL_EN) ?: "Absorption Window"
                val labelAr = intent.getStringExtra(EXTRA_LABEL_AR) ?: "فترة الامتصاص"
                val totalSec = intent.getIntExtra(EXTRA_SECONDS, 45 * 60).coerceAtLeast(10)

                val state = ActiveTimerState(
                    id = id,
                    labelEn = labelEn,
                    labelAr = labelAr,
                    totalSeconds = totalSec,
                    remainingSeconds = totalSec,
                    isRunning = true,
                    isCompleted = false
                )
                updateState(state)
                startForeground(ONGOING_NOTIF_ID, buildOngoingNotification(state))
                startTicker()
            }

            ACTION_PAUSE_RESUME -> {
                val cur = _timerFlow.value ?: return START_NOT_STICKY
                if (cur.isCompleted) return START_NOT_STICKY
                val updated = cur.copy(isRunning = !cur.isRunning)
                updateState(updated)
                if (updated.isRunning) {
                    startTicker()
                } else {
                    tickerJob?.cancel()
                }
                NotificationManagerCompat.from(this)
                    .notify(ONGOING_NOTIF_ID, buildOngoingNotification(updated))
            }

            ACTION_ADD_MINUTE -> {
                val cur = _timerFlow.value ?: return START_NOT_STICKY
                val updated = cur.copy(
                    totalSeconds = cur.totalSeconds + 60,
                    remainingSeconds = cur.remainingSeconds + 60,
                    isCompleted = false
                )
                updateState(updated)
                NotificationManagerCompat.from(this)
                    .notify(ONGOING_NOTIF_ID, buildOngoingNotification(updated))
            }

            ACTION_STOP -> {
                tickerJob?.cancel()
                updateState(null)
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    private fun startTicker() {
        tickerJob?.cancel()
        tickerJob = serviceScope.launch {
            while (isActive) {
                delay(1000L)
                val cur = _timerFlow.value ?: break
                if (!cur.isRunning || cur.isCompleted) break

                val nextRem = (cur.remainingSeconds - 1).coerceAtLeast(0)
                if (nextRem == 0) {
                    val doneState = cur.copy(
                        remainingSeconds = 0,
                        isRunning = false,
                        isCompleted = true
                    )
                    updateState(doneState)
                    onTimerFinished(doneState)
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                    break
                } else {
                    val runningState = cur.copy(remainingSeconds = nextRem)
                    updateState(runningState)
                    NotificationManagerCompat.from(this@AbsorptionTimerService)
                        .notify(ONGOING_NOTIF_ID, buildOngoingNotification(runningState))
                }
            }
        }
    }

    private fun updateState(state: ActiveTimerState?) {
        _timerFlow.value = state
        repository.saveActiveTimer(state)
    }

    private fun onTimerFinished(state: ActiveTimerState) {
        if (repository.isVibrationEnabled()) {
            triggerCompletionVibration()
        }
        val lang = repository.getLanguage()
        val title = if (lang == AppLanguage.AR) {
            "اكتمل المؤقت: ${state.labelAr}"
        } else {
            "Timer Complete: ${state.labelEn}"
        }
        val body = if (lang == AppLanguage.AR) {
            "انتهت فترة الانتظار والامتصاص. يمكنك الانتقال للخطوة التالية بأمان."
        } else {
            "Absorption wait window finished. You can safely proceed to the next step."
        }

        val openIntent = PendingIntent.getActivity(
            this,
            710,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val doneNotif = NotificationCompat.Builder(this, NotificationHelper.CHANNEL_TIMERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setContentIntent(openIntent)
            .build()

        try {
            NotificationManagerCompat.from(this).notify(DONE_NOTIF_ID, doneNotif)
        } catch (_: SecurityException) {
            // Ignored if notification permission was revoked
        }
    }

    private fun triggerCompletionVibration() {
        try {
            val pattern = longArrayOf(0, 250, 150, 350)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
            } else {
                @Suppress("DEPRECATION")
                val v = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                v.vibrate(VibrationEffect.createWaveform(pattern, -1))
            }
        } catch (_: Exception) {
            // Hardware vibrator unavailable
        }
    }

    private fun buildOngoingNotification(state: ActiveTimerState) =
        NotificationCompat.Builder(this, NotificationHelper.CHANNEL_TIMERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(state.displayLabel(repository.getLanguage()))
            .setContentText(formatSeconds(state.remainingSeconds))
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(
                PendingIntent.getActivity(
                    this,
                    711,
                    Intent(this, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            .build()

    override fun onBind(intent: Intent?): IBinder? = null
}
