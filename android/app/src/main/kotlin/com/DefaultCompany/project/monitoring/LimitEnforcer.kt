package com.DefaultCompany.project.monitoring

import android.app.usage.UsageStatsManager
import android.content.Context
import android.util.Log
import java.util.Calendar

/**
 * Decides, given a [LimitRule] and the current device state, whether a
 * package launch should be allowed or blocked. Pure-ish: the only side
 * channel is a tiny in-memory cache of "today's foreground time per package"
 * to avoid hitting [UsageStatsManager] on every accessibility event.
 *
 * Decisions are *advisory* — the caller (the AccessibilityService) actually
 * performs the home-button bounce; this class just answers the question.
 */
object LimitEnforcer {
    private const val TAG = "LimitEnforcer"
    private const val USAGE_CACHE_TTL_MS = 30_000L

    sealed class Decision {
        object Allow : Decision()
        data class Block(val reason: String, val code: String) : Decision()
    }

    /** Per-package today-usage cache. Key = package name, value = (timeMs, fetchedAtMs). */
    private val usageCache = HashMap<String, Pair<Long, Long>>()

    /**
     * Evaluate [rule] against [nowMs]. Returns Allow when the rule does not
     * currently restrict the app; Block (with a human-readable reason) when
     * either the hour window is outside the allowed range OR the daily
     * budget has been spent.
     *
     * The hour comparison treats the window as half-open [start, end): a
     * 16..19 window allows 16:00–18:59 and blocks at 19:00. An end of 24
     * means "until midnight."
     */
    fun evaluate(
        ctx: Context,
        rule: LimitRule,
        nowMs: Long = System.currentTimeMillis(),
    ): Decision {
        if (!rule.isMeaningful()) return Decision.Allow

        // 0) Time-pass bypass — if the kid has spent Stars on this package
        //    and the parent has approved, suppress limit enforcement until
        //    the pass expires. Checked against the local clock with an O(1)
        //    SharedPreferences lookup; no network call.
        if (TimePassCache.hasActivePass(ctx, rule.packageName, nowMs)) {
            return Decision.Allow
        }

        // 1) Hour window check.
        val start = rule.allowedStartHour
        val end = rule.allowedEndHour
        if (start != null && end != null) {
            val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
            val hour = cal.get(Calendar.HOUR_OF_DAY)
            val withinWindow = if (start < end) {
                hour in start until end
            } else {
                // Wrapped window (e.g. 22..6): allowed if before end OR after start.
                hour >= start || hour < end
            }
            if (!withinWindow) {
                val label = "%02d:00–%02d:00".format(start, end)
                return Decision.Block(
                    reason = "Allowed only between $label",
                    code = "OUTSIDE_ALLOWED_HOURS",
                )
            }
        }

        // 2) Daily budget check. Only consult UsageStatsManager when there
        // actually is a daily cap — querying is cheap but not free, and the
        // hour-only case would otherwise pay for nothing.
        val cap = rule.dailyMinutes
        if (cap != null && cap > 0) {
            val usedMs = todayUsageMs(ctx, rule.packageName, nowMs)
            val capMs = cap.toLong() * 60_000L
            if (usedMs >= capMs) {
                return Decision.Block(
                    reason = "Daily limit of ${cap}m reached",
                    code = "DAILY_BUDGET_REACHED",
                )
            }
        }

        return Decision.Allow
    }

    /**
     * Today's foreground time for [pkg] in ms. Cached for 30s to keep the
     * AccessibilityService responsive — the kid can't sneak past the limit
     * by more than ~30s of additional play.
     */
    private fun todayUsageMs(ctx: Context, pkg: String, nowMs: Long): Long {
        val cached = usageCache[pkg]
        if (cached != null && nowMs - cached.second < USAGE_CACHE_TTL_MS) {
            return cached.first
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
            // queryUsageStats is bucketed and can lag a few minutes behind real
            // events, but it's the cheapest read for a per-package today total.
            // For limit enforcement that lag is fine — we'd rather block 2 min
            // late than burn battery walking the events stream every launch.
            val stats = usm.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY,
                dayStart,
                nowMs,
            ) ?: emptyList()
            stats.firstOrNull { it.packageName == pkg }?.totalTimeInForeground ?: 0L
        } catch (e: Exception) {
            Log.w(TAG, "todayUsageMs($pkg): $e")
            0L
        }
        usageCache[pkg] = total to nowMs
        return total
    }

    /** Drop the in-memory usage cache; call when limits change so a freshly
     *  set budget takes effect immediately rather than after the TTL. */
    fun invalidateUsageCache() {
        usageCache.clear()
    }
}
