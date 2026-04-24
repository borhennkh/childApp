package com.DefaultCompany.project.monitoring

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.util.Log

/**
 * Best-effort "what app is currently in the foreground" probe built on top
 * of [UsageStatsManager]. Used by the 30s MonitoringService tick to catch
 * apps whose limits flipped while the kid was already inside — the
 * accessibility-event path can't fire if the app never loses focus.
 *
 * Returns null when Usage Access isn't granted or no foreground event was
 * observed in the recent window. Never throws — the tick must stay cheap.
 */
object ForegroundAppDetector {
    private const val TAG = "ForegroundAppDetector"
    private const val LOOKBACK_MS = 10_000L

    fun currentForeground(context: Context): String? {
        val usm = context.applicationContext
            .getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return null
        val end = System.currentTimeMillis()
        val start = end - LOOKBACK_MS
        return try {
            val events = usm.queryEvents(start, end)
            val e = UsageEvents.Event()
            var lastFgPkg: String? = null
            var lastFgTs = 0L
            var lastBgTs = 0L
            var lastBgPkg: String? = null
            while (events.hasNextEvent()) {
                events.getNextEvent(e)
                when (e.eventType) {
                    UsageEvents.Event.MOVE_TO_FOREGROUND -> {
                        lastFgPkg = e.packageName
                        lastFgTs = e.timeStamp
                    }
                    UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                        lastBgPkg = e.packageName
                        lastBgTs = e.timeStamp
                    }
                }
            }
            // If the last foreground event is newer than the last background
            // event (or there was no background event for that package), the
            // foreground app hasn't been replaced yet.
            if (lastFgPkg == null) return null
            if (lastBgTs > lastFgTs && lastBgPkg == lastFgPkg) return null
            lastFgPkg
        } catch (ex: Exception) {
            Log.w(TAG, "currentForeground: $ex")
            null
        }
    }
}
