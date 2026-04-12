package com.DefaultCompany.project.service

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import com.DefaultCompany.project.monitoring.AppKiller
import com.DefaultCompany.project.monitoring.DjangoApi
import com.DefaultCompany.project.monitoring.MonitoringPrefs
import com.DefaultCompany.project.monitoring.UsageStatsUploader
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Foreground service: polls Django every 30s, syncs block list, uploads usage hourly.
 */
class MonitoringService : Service() {

    companion object {
        private const val TAG = "MonitoringService"
        const val NOTIFICATION_ID = 7101
        private const val CHANNEL_ID = "smartscreens_monitoring"
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val running = AtomicBoolean(false)

    private val pollRunnable = object : Runnable {
        override fun run() {
            if (!running.get()) return
            Thread {
                try {
                    runTick()
                } catch (e: Exception) {
                    Log.e(TAG, "tick failed", e)
                }
            }.start()
            mainHandler.postDelayed(this, 30_000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (MonitoringPrefs.getDeviceId(this) == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        startForegroundNotification()
        if (running.compareAndSet(false, true)) {
            mainHandler.post(pollRunnable)
        }
        return START_STICKY
    }

    private fun runTick() {
        val ctx = applicationContext
        DjangoApi.updateDeviceStatus(ctx)

        val pending = DjangoApi.fetchPendingCommands(ctx)
        for (i in 0 until pending.length()) {
            val o = pending.getJSONObject(i)
            val id = o.optString("id", "")
            val type = o.optString("type", "")
            val pkg = o.optString("package_name", "")
            val appName = o.optString("app_name", pkg)
            if (id.isEmpty() || pkg.isEmpty()) continue
            when (type) {
                "BLOCK" -> {
                    MonitoringPrefs.addBlocked(ctx, pkg, appName)
                    if (!AppKiller.isOurPackage(ctx, pkg)) {
                        AppKiller.killPackage(ctx, pkg)
                    }
                }
                "UNBLOCK" -> MonitoringPrefs.removeBlocked(ctx, pkg)
            }
            DjangoApi.postCommandStatus(ctx, id, "DONE")
        }

        val blockedRemote = DjangoApi.fetchBlockedAppsArray(ctx)
        MonitoringPrefs.replaceFromServerBlockedList(ctx, blockedRemote)

        val deviceId = MonitoringPrefs.getDeviceId(ctx) ?: return
        val now = System.currentTimeMillis()
        if (now - MonitoringPrefs.lastUsageUploadMs(ctx) >= 3_600_000L) {
            val payload = UsageStatsUploader.buildTodayPayload(ctx, deviceId)
            if (payload != null && DjangoApi.postAppUsage(ctx, payload)) {
                MonitoringPrefs.setLastUsageUploadMs(ctx, now)
            }
        }
    }

    private fun startForegroundNotification() {
        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID,
                "SmartScreens monitoring",
                NotificationManager.IMPORTANCE_LOW,
            )
            nm.createNotificationChannel(ch)
        }
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("SmartScreens")
            .setContentText("Parental controls are active")
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setOngoing(true)
            .build()
        startForeground(NOTIFICATION_ID, notification)
    }

    override fun onDestroy() {
        running.set(false)
        mainHandler.removeCallbacks(pollRunnable)
        super.onDestroy()
    }
}
