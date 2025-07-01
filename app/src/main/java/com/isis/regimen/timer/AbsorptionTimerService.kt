package com.isis.regimen.timer

import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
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
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

class AbsorptionTimerService : Service() {

    private var serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var tickerJob: Job? = null
    private lateinit var repository: RegimenRepository

    companion object {
        const val ACTION_START = "com.isis.regimen.timer.START"
        const val ACTION_RESUME = "com.isis.regimen.timer.RESUME"
        const val ACTION_PAUSE_RESUME = "com.isis.regimen.timer.PAUSE_RESUME"
        const val ACTION_ADD_MINUTE = "com.isis.regimen.timer.ADD_MINUTE"
        const val ACTION_STOP = "com.isis.regimen.timer.STOP"
        const val ACTION_ALARM_FIRED = "com.isis.regimen.timer.ALARM_FIRED"

        const val EXTRA_ID = "timer_id"
        const val EXTRA_LABEL_EN = "timer_label_en"
        const val EXTRA_LABEL_AR = "timer_label_ar"
        const val EXTRA_SECONDS = "timer_seconds"

        private const val ONGOING_NOTIF_ID = 701
        private const val DONE_NOTIF_ID = 702
        private const val REQUEST_OPEN = 711
        private const val REQUEST_PAUSE = 712
        private const val REQUEST_EXTEND = 713
        private const val REQUEST_STOP = 714

        private val _timerFlow = MutableStateFlow<ActiveTimerState?>(null)
        val timerFlow: StateFlow<ActiveTimerState?> = _timerFlow.asStateFlow()

        fun formatSeconds(sec: Int): String = TimerMath.formatSeconds(sec)

        /**
         * Restores the persisted countdown into the UI and, when it is still
         * running, asks the service to re-attach so an app restart does not
         * silently kill an active timer. Always recomputes the remainder from
         * the stored deadline so a stale in-memory value is never displayed.
         */
        fun syncFromStorage(context: Context) {
            val repo = RegimenRepository(context)
            val stored = repo.getActiveTimer()
            if (stored == null) {
                _timerFlow.value = null
                return
            }

            val now = System.currentTimeMillis()
            val refreshed = when {
                stored.isRunning && stored.endEpochMillis > 0 -> {
                    val remaining = TimerMath.remainingSecondsAt(stored.endEpochMillis, now)
                    if (remaining <= 0) {
                        stored.copy(
                            remainingSeconds = 0,
                            endEpochMillis = 0L,
                            isRunning = false,
                            isCompleted = true
                        )
                    } else {
                        stored.copy(remainingSeconds = remaining)
                    }
                }
                else -> stored
            }
            if (refreshed != stored) repo.saveActiveTimer(refreshed)
            _timerFlow.value = refreshed

            if (refreshed.isRunning && !refreshed.isCompleted) {
                val intent = Intent(context, AbsorptionTimerService::class.java).apply {
                    action = ACTION_RESUME
                }
                runCatching { context.startForegroundService(intent) }
            }
        }

        fun startTimer(
            context: Context,
            id: String,
            labelEn: String,
            labelAr: String,
            durationMinutes: Int
        ) {
            val seconds = TimerMath.sanitizeDuration(durationMinutes * 60)
            val intent = Intent(context, AbsorptionTimerService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_ID, id)
                putExtra(EXTRA_LABEL_EN, labelEn)
                putExtra(EXTRA_LABEL_AR, labelAr)
                putExtra(EXTRA_SECONDS, seconds)
            }
            runCatching { context.startForegroundService(intent) }
        }

        fun sendCommand(context: Context, action: String) {
            val intent = Intent(context, AbsorptionTimerService::class.java).apply {
                this.action = action
            }
            // Foreground-service PendingIntent path keeps controls usable from the
            // notification even while the app is in the background. Starting a
            // service can be refused by the platform; never crash the caller.
            runCatching { context.startForegroundService(intent) }
        }
    }

    override fun onCreate() {
        super.onCreate()
        repository = RegimenRepository(this)
        NotificationHelper.createNotificationChannels(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (_timerFlow.value == null) {
            _timerFlow.value = repository.getActiveTimer()
        }
        val action = intent?.action

        // All control entry points arrive through startForegroundService (UI and
        // notification actions), so the service must post a foreground
        // notification even when the command turns out to be a no-op.
        val current = _timerFlow.value
        startForegroundCompat(
            if (current != null) buildOngoingNotification(current)
            else buildPlaceholderNotification()
        )

        when (action) {
            ACTION_START -> {
                val id = intent.getStringExtra(EXTRA_ID) ?: "custom"
                val labelEn = intent.getStringExtra(EXTRA_LABEL_EN) ?: "Absorption Window"
                val labelAr = intent.getStringExtra(EXTRA_LABEL_AR) ?: "فترة الامتصاص"
                val totalSec = TimerMath.sanitizeDuration(
                    intent.getIntExtra(EXTRA_SECONDS, 45 * 60)
                )
                val state = ActiveTimerState(
                    id = id,
                    labelEn = labelEn,
                    labelAr = labelAr,
                    totalSeconds = totalSec,
                    remainingSeconds = totalSec,
                    endEpochMillis = TimerMath.endTimeFromNow(System.currentTimeMillis(), totalSec),
                    isRunning = true,
                    isCompleted = false
                )
                updateState(state)
                startForegroundCompat(buildOngoingNotification(state))
                startTicker()
                TimerAlarmScheduler.schedule(this, state.endEpochMillis)
            }

            ACTION_RESUME, ACTION_ALARM_FIRED, null -> {
                val cur = _timerFlow.value
                if (cur == null || cur.isCompleted) {
                    stopSelfSafely()
                    return START_NOT_STICKY
                }
                val remaining = if (cur.isRunning) {
                    TimerMath.remainingSecondsAt(
                        if (cur.endEpochMillis > 0) cur.endEpochMillis
                        else TimerMath.resumedEndTime(System.currentTimeMillis(), cur.remainingSeconds),
                        System.currentTimeMillis()
                    )
                } else {
                    cur.remainingSeconds
                }
                if (cur.isRunning && remaining <= 0) {
                    finish(cur)
                } else if (cur.isRunning) {
                    val refreshed = if (cur.endEpochMillis > 0) {
                        cur.copy(remainingSeconds = remaining)
                    } else {
                        val end = TimerMath.resumedEndTime(System.currentTimeMillis(), remaining)
                        cur.copy(remainingSeconds = remaining, endEpochMillis = end)
                    }
                    updateState(refreshed)
                    startForegroundCompat(buildOngoingNotification(refreshed))
                    startTicker()
                    TimerAlarmScheduler.schedule(this, refreshed.endEpochMillis)
                }
            }

            ACTION_PAUSE_RESUME -> {
                val cur = _timerFlow.value
                if (cur == null || cur.isCompleted) {
                    stopSelfSafely()
                    return START_NOT_STICKY
                }
                if (cur.isRunning) {
                    val remaining = TimerMath.remainingSecondsAt(
                        cur.endEpochMillis,
                        System.currentTimeMillis()
                    )
                    tickerJob?.cancel()
                    TimerAlarmScheduler.cancel(this)
                    val paused = cur.copy(
                        remainingSeconds = remaining,
                        endEpochMillis = 0L,
                        isRunning = false
                    )
                    updateState(paused)
                    notifyOngoing(paused)
                } else {
                    val remaining = cur.remainingSeconds.coerceAtLeast(0)
                    if (remaining <= 0) {
                        finish(cur)
                        return START_NOT_STICKY
                    }
                    val resumed = cur.copy(
                        endEpochMillis = TimerMath.resumedEndTime(
                            System.currentTimeMillis(),
                            remaining
                        ),
                        isRunning = true,
                        isCompleted = false
                    )
                    updateState(resumed)
                    notifyOngoing(resumed)
                    startTicker()
                    TimerAlarmScheduler.schedule(this, resumed.endEpochMillis)
                }
            }

            ACTION_ADD_MINUTE -> {
                val cur = _timerFlow.value ?: return START_NOT_STICKY
                if (cur.isCompleted) return START_NOT_STICKY
                val updated = if (cur.isRunning) {
                    val end = TimerMath.extendedEndTime(
                        cur.endEpochMillis,
                        System.currentTimeMillis(),
                        60
                    )
                    cur.copy(
                        totalSeconds = cur.totalSeconds + 60,
                        endEpochMillis = end,
                        remainingSeconds = TimerMath.remainingSecondsAt(end, System.currentTimeMillis())
                    )
                } else {
                    cur.copy(
                        totalSeconds = cur.totalSeconds + 60,
                        remainingSeconds = cur.remainingSeconds + 60
                    )
                }
                updateState(updated)
                notifyOngoing(updated)
                if (updated.isRunning) {
                    startTicker()
                    TimerAlarmScheduler.schedule(this, updated.endEpochMillis)
                }
            }

            ACTION_STOP -> {
                tickerJob?.cancel()
                TimerAlarmScheduler.cancel(this)
                _timerFlow.value = null
                repository.saveActiveTimer(null)
                ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }
        return START_STICKY
    }

    private fun startTicker() {
        tickerJob?.cancel()
        tickerJob = serviceScope.launch {
            while (isActive) {
                val cur = _timerFlow.value ?: break
                if (!cur.isRunning || cur.isCompleted) break

                val remaining = TimerMath.remainingSecondsAt(
                    cur.endEpochMillis,
                    System.currentTimeMillis()
                )
                if (remaining <= 0) {
                    finish(cur)
                    break
                }
                if (remaining != cur.remainingSeconds) {
                    val running = cur.copy(remainingSeconds = remaining)
                    updateState(running)
                    notifyOngoing(running)
                }
                // Poll faster than one second so the displayed second changes
                // on time without accumulating coroutine-delay drift.
                delay(400L)
            }
        }
    }

    private fun updateState(state: ActiveTimerState?) {
        _timerFlow.value = state
        repository.saveActiveTimer(state)
    }

    private fun finish(cur: ActiveTimerState) {
        val doneState = cur.copy(
            remainingSeconds = 0,
            endEpochMillis = 0L,
            isRunning = false,
            isCompleted = true
        )
        tickerJob?.cancel()
        TimerAlarmScheduler.cancel(this)
        updateState(doneState)
        onTimerFinished(doneState)
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun notifyOngoing(state: ActiveTimerState) {
        if (!NotificationHelper.canPostNotifications(this)) return
        try {
            NotificationManagerCompat.from(this)
                .notify(ONGOING_NOTIF_ID, buildOngoingNotification(state))
        } catch (_: SecurityException) {
            // The user revoked POST_NOTIFICATIONS between the check and the post.
        }
    }

    private fun onTimerFinished(state: ActiveTimerState) {
        if (repository.isVibrationEnabled()) {
            triggerCompletionVibration()
        }
        if (!NotificationHelper.canPostNotifications(this)) return
        val lang = repository.getLanguage()
        val title = if (lang == AppLanguage.AR) {
            "اكتمل المؤقت: ${state.labelAr}"
        } else {
            "Timer Complete: ${state.labelEn}"
        }
        val body = if (lang == AppLanguage.AR) {
            "انتهت فترة الانتظار والامتصاص. يمكنك الانتقال للخطوة التالية."
        } else {
            "Absorption wait window finished. You can proceed to the next step."
        }

        val openIntent = PendingIntent.getActivity(
            this,
            REQUEST_OPEN + 10,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val doneNotif = NotificationCompat.Builder(this, NotificationHelper.CHANNEL_TIMER_ALERTS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
            .setContentIntent(openIntent)
            .build()

        try {
            NotificationManagerCompat.from(this).notify(DONE_NOTIF_ID, doneNotif)
        } catch (_: SecurityException) {
            // Notifications can be revoked while the timer is running.
        }
    }

    private fun triggerCompletionVibration() {
        runCatching {
            val pattern = longArrayOf(0, 250, 150, 350)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
            } else {
                @Suppress("DEPRECATION")
                val v = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                v.vibrate(VibrationEffect.createWaveform(pattern, -1))
            }
        }
    }

    private fun buildOngoingNotification(state: ActiveTimerState): android.app.Notification {
        val lang = repository.getLanguage()
        val pausedLabel = if (lang == AppLanguage.AR) "استئناف" else "Resume"
        val pauseLabel = if (lang == AppLanguage.AR) "إيقاف مؤقت" else "Pause"
        val stopLabel = if (lang == AppLanguage.AR) "إنهاء" else "Stop"

        val progress = (TimerMath.progress(state.totalSeconds, state.remainingSeconds) * 100).toInt()

        return NotificationCompat.Builder(this, NotificationHelper.CHANNEL_TIMERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(state.displayLabel(lang))
            .setContentText(TimerMath.formatSeconds(state.remainingSeconds))
            .setStyle(
                NotificationCompat.BigTextStyle().bigText(
                    if (state.isRunning) {
                        if (lang == AppLanguage.AR) "قيد العد التنازلي"
                        else "Countdown running"
                    } else {
                        if (lang == AppLanguage.AR) "متوقف مؤقتاً" else "Paused"
                    }
                )
            )
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
            .setProgress(100, progress, false)
            .setContentIntent(
                PendingIntent.getActivity(
                    this,
                    REQUEST_OPEN,
                    Intent(this, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            .addAction(
                0,
                if (state.isRunning) pauseLabel else pausedLabel,
                controlPendingIntent(REQUEST_PAUSE, ACTION_PAUSE_RESUME)
            )
            .addAction(0, "+1m", controlPendingIntent(REQUEST_EXTEND, ACTION_ADD_MINUTE))
            .addAction(0, stopLabel, controlPendingIntent(REQUEST_STOP, ACTION_STOP))
            .build()
    }

    private fun buildPlaceholderNotification(): android.app.Notification =
        NotificationCompat.Builder(this, NotificationHelper.CHANNEL_TIMERS)
            .setSmallIcon(R.drawable.ic_stat_isis)
            .setContentTitle(getString(R.string.app_name))
            .setContentText(getString(R.string.timer_no_active))
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()

    private fun controlPendingIntent(requestCode: Int, action: String): PendingIntent =
        PendingIntent.getForegroundService(
            this,
            requestCode,
            Intent(this, AbsorptionTimerService::class.java).apply { this.action = action },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    private fun startForegroundCompat(notification: android.app.Notification) {
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
        } else {
            0
        }
        ServiceCompat.startForeground(this, ONGOING_NOTIF_ID, notification, type)
    }

    private fun stopSelfSafely() {
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        tickerJob?.cancel()
        serviceScope.cancel()
        // A new instance gets a fresh scope; cancel() would otherwise leave this
        // service unable to restart if the system reuses the object.
        serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
