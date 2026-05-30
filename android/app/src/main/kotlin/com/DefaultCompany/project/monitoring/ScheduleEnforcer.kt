package com.DefaultCompany.project.monitoring

import android.app.usage.UsageStatsManager
import android.content.Context
import android.util.Log
import java.util.Calendar

/**
 * Decides, given the active [ScheduleRule] and the current device state,
 * whether *any* application launch should be blocked because the device is
 * outside its parent-configured usage window or has hit the daily cap.
 *
 * Three independent conditions evaluated in order:
 *   1. Scope check — schedule may apply only on weekdays or weekends.
 *   2. Allowed-hours window — if outside, block.
 *   3. Daily cap — total foreground time across all apps reached the limit.
 *
 * Whole-device total usage is cached for 30 s to keep the AccessibilityService
 * responsive without polling [UsageStatsManager] on every window event.
 */
object ScheduleEnforcer {
    private const val TAG = "ScheduleEnforcer"
    private const val USAGE_CACHE_TTL_MS = 30_000L

    sealed class Decision {
        object Allow : Decision()
        data class Block(val reason: String, val code: String) : Decision()
    }

    // (timeMs, fetchedAtMs) — only one entry needed because the schedule is
    // device-wide rather than per-package.
    @Volatile private var cachedDeviceUsageMs: Long = 0L
    @Volatile private var cachedAtMs: Long = 0L

    fun evaluate(
        ctx: Context,
        rule: ScheduleRule,
        nowMs: Long = System.currentTimeMillis(),
    ): Decision {
        if (!rule.isMeaningful()) return Decision.Allow

        // 1) Scope check — does the schedule apply today?
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val isWeekend = cal.get(Calendar.DAY_OF_WEEK).let {
            it == Calendar.SATURDAY || it == Calendar.SUNDAY
        }
        when (rule.appliesTo) {
            "weekdays" -> if (isWeekend) return Decision.Allow
            "weekends" -> if (!isWeekend) return Decision.Allow
            // "all" / unknown -> applies every day
        }

        // 2) Allowed-hours window. Same half-open semantics as LimitEnforcer:
        //    [start, end). end = 24 means "until midnight". Wrapped windows
        //    (e.g. 22..6 for nighttime block) are supported.
        val start = rule.allowedStartHour
        val end = rule.allowedEndHour
        if (start != null && end != null) {
            val hour = cal.get(Calendar.HOUR_OF_DAY)
            val withinWindow = if (start < end) {
                hour in start until end
            } else {
                hour >= start || hour < end
            }
            if (!withinWindow) {
                val label = "%02d:00–%02d:00".format(start, end)
                return Decision.Block(
                    reason = "Device usable only between $label",
                    code = "OUTSIDE_ALLOWED_HOURS",
                )
            }
        }

        // 3) Daily cap check. Sum of foreground time across every package
        //    since midnight; if it exceeds the cap the device is locked
        //    until tomorrow.
        val cap = rule.dailyMinutes
        if (cap != null && cap > 0) {
            val usedMs = todayDeviceUsageMs(ctx, nowMs)
            val capMs = cap.toLong() * 60_000L
            if (usedMs >= capMs) {
                return Decision.Block(
                    reason = "Daily device limit of ${cap}m reached",
                    code = "DAILY_BUDGET_REACHED",
                )
            }
        }

        return Decision.Allow
    }

    /**
     * Total foreground time on the device today (ms across all packages).
     * Cached for 30 s. Returns 0 when Usage Access has been revoked.
     */
    private fun todayDeviceUsageMs(ctx: Context, nowMs: Long): Long {
        if (nowMs - cachedAtMs < USAGE_CACHE_TTL_MS && cachedAtMs > 0) {
            return cachedDeviceUsageMs
        }

        val usm = ctx.applicationContext
            .getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return 0L

        val cal = Calendar.getInstance().apply {
            timeInMillis = nowMs
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val dayStart = cal.timeInMillis
        val total = try {
            val stats = usm.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY,
                dayStart,
                nowMs,
            ) ?: emptyList()
            // Exclude our own package so the parent-configured nudges and the
            // setup screen don't count against the kid's daily budget.
            stats.asSequence()
                .filter { it.packageName != ctx.packageName }
                .sumOf { it.totalTimeInForeground }
        } catch (e: Exception) {
            Log.w(TAG, "todayDeviceUsageMs: $e")
            0L
        }
        cachedDeviceUsageMs = total
        cachedAtMs = nowMs
        return total
    }

    /** Drop the in-memory device-usage cache. Called when the schedule
     *  changes so a freshly-tightened cap bites immediately. */
    fun invalidateUsageCache() {
        cachedAtMs = 0L
        cachedDeviceUsageMs = 0L
    }
}
