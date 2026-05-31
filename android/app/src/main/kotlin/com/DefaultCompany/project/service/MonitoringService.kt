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
import com.DefaultCompany.project.monitoring.ForegroundAppDetector
import com.DefaultCompany.project.monitoring.LimitEnforcer
import com.DefaultCompany.project.monitoring.LimitsCache
import com.DefaultCompany.project.monitoring.MonitoringPrefs
import com.DefaultCompany.project.monitoring.ScheduleCache
import com.DefaultCompany.project.monitoring.ScheduleEnforcer
import com.DefaultCompany.project.monitoring.TimePassCache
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
            // Reset upload timestamp so usage data is uploaded immediately on
            // every service start — avoids stale 0-minute records surviving restarts.
            MonitoringPrefs.setLastUsageUploadMs(this, 0L)
            mainHandler.post(pollRunnable)
            DjangoApi.pushInstalledAppsBackground(this)
        }
        return START_STICKY
    }

    private fun runTick() {
        val ctx = applicationContext
        DjangoApi.updateDeviceStatus(ctx)

        var syncRequested = false
        val pending = DjangoApi.fetchPendingCommands(ctx)
        for (i in 0 until pending.length()) {
            val o = pending.getJSONObject(i)
            val id = o.optString("id", "")
            val type = o.optString("type", "")
            val pkg = o.optString("package_name", "")
            val appName = o.optString("app_name", pkg)
            if (id.isEmpty()) continue
            when (type) {
                "SYNC_NOW" -> {
                    // Parent asked for fresh data — ack the command, then
                    // bypass the 15-min upload throttle below.
                    syncRequested = true
                    DjangoApi.postCommandStatus(ctx, id, "DONE")
                }
                "BLOCK" -> {
                    if (pkg.isEmpty()) continue
                    MonitoringPrefs.addBlocked(ctx, pkg, appName)
                    if (!AppKiller.isOurPackage(ctx, pkg)) {
                        AppKiller.killPackage(ctx, pkg)
                    }
                    DjangoApi.postCommandStatus(ctx, id, "DONE")
                }
                "UNBLOCK" -> {
                    if (pkg.isEmpty()) continue
                    MonitoringPrefs.removeBlocked(ctx, pkg)
                    DjangoApi.postCommandStatus(ctx, id, "DONE")
                }
            }
        }

        val blockedRemote = DjangoApi.fetchBlockedAppsArray(ctx)
        MonitoringPrefs.replaceFromServerBlockedList(ctx, blockedRemote)

        // Layer 2 enforcement: pull the current per-app limits and drop the
        // in-memory usage cache so a freshly-tightened budget bites on the
        // very next accessibility event instead of after the cache TTL.
        val limitsRemote = DjangoApi.fetchLimitsArray(ctx)
        LimitsCache.replaceFromServer(ctx, limitsRemote)
        LimitEnforcer.invalidateUsageCache()

        // Layer 3 enforcement: pull the global device schedule (US-21) and
        // refresh its cache so the active-hours window / daily cap are
        // re-evaluated on the next accessibility event.
        val scheduleRemote = DjangoApi.fetchDeviceSchedule(ctx)
        ScheduleCache.replaceFromServer(ctx, scheduleRemote)
        ScheduleEnforcer.invalidateUsageCache()

        // Shop enforcement: pull active Stars-for-app-time passes so a kid
        // who's paid to unlock an app isn't bounced by limits or schedule.
        // Same 30s cadence as the other caches; expiry is checked against
        // the local clock on every lookup so a recently-expired pass takes
        // effect mid-tick without a server round-trip.
        val timePassesRemote = DjangoApi.fetchActiveTimePasses(ctx)
        TimePassCache.replaceFromServer(ctx, timePassesRemote)

        // Catch the "kid is already inside an app when the limit / schedule
        // kicks in" case the accessibility path can't handle (no new window
        // event ever fires). Cheap: one UsageStatsManager probe per check.
        enforceLimitOnForeground(ctx)
        enforceScheduleOnForeground(ctx)

        val deviceId = MonitoringPrefs.getDeviceId(ctx) ?: return
        val now = System.currentTimeMillis()
        // Upload every 15 minutes, OR immediately when the parent requests a sync.
        val throttled = now - MonitoringPrefs.lastUsageUploadMs(ctx) < 900_000L
        if (syncRequested || !throttled) {
            val payload = UsageStatsUploader.buildTodayPayload(ctx, deviceId)
            if (payload != null) {
                val totalTime = payload.optLong("total_screen_time", 0L)
                // Only mark as uploaded if we actually got real data.
                // If Usage Access is not granted, queryUsageStats returns empty
                // results → total_screen_time = 0, which would block the next
                // real upload for 15 min. Skip setting the timestamp so we retry.
                if (DjangoApi.postAppUsage(ctx, payload) && totalTime > 0L) {
                    MonitoringPrefs.setLastUsageUploadMs(ctx, now)
                }
            }
        }
    }

    /**
     * Watchdog for the "already inside the app" case. Runs once per 30s tick.
     * If the currently-foreground package has a limit and that limit now
     * blocks, we bounce to home via the accessibility service and kill any
     * background/cached processes. Hard-block foreground enforcement is left
     * to the BLOCK command path + accessibility events — scope is limits only.
     */
    private fun enforceLimitOnForeground(ctx: android.content.Context) {
        val fgPkg = ForegroundAppDetector.currentForeground(ctx) ?: return
        if (AppKiller.isOurPackage(ctx, fgPkg)) return
        // Hard-blocked packages already get handled by accessibility on entry;
        // don't double-log a limit-style attempt for them.
        if (MonitoringPrefs.isBlocked(ctx, fgPkg)) return

        val rule = LimitsCache.getRule(ctx, fgPkg) ?: return
        val decision = LimitEnforcer.evaluate(ctx, rule)
        if (decision !is LimitEnforcer.Decision.Block) return

        BlockingAccessibilityService.bounceHome()
        AppKiller.killPackage(ctx, fgPkg)
        DjangoApi.reportBlockedAttemptBackground(
            ctx, fgPkg, rule.appName, decision.code,
        )
    }

    /**
     * Watchdog for the device-wide schedule (US-21). Fires whenever the
     * 30 s tick runs and a schedule is configured: if the kid is currently
     * inside any non-system app while the schedule blocks the device, we
     * bounce home and log a single BlockedAttempt against the foreground
     * package (so the parent's history shows what the kid was using when
     * the schedule kicked in). Scope intentionally excludes our own
     * package so the parent-configured nudges and the setup screen never
     * trigger a self-bounce.
     */
    private fun enforceScheduleOnForeground(ctx: android.content.Context) {
        val rule = ScheduleCache.getRule(ctx) ?: return
        val fgPkg = ForegroundAppDetector.currentForeground(ctx) ?: return
        if (AppKiller.isOurPackage(ctx, fgPkg)) return
        // Don't bounce a package the kid has paid to unlock (shop time-pass).
        if (TimePassCache.hasActivePass(ctx, fgPkg)) return

        val decision = ScheduleEnforcer.evaluate(ctx, rule)
        if (decision !is ScheduleEnforcer.Decision.Block) return

        BlockingAccessibilityService.bounceHome()
        AppKiller.killPackage(ctx, fgPkg)
        DjangoApi.reportBlockedAttemptBackground(
            ctx, fgPkg, fgPkg, decision.code,
        )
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
