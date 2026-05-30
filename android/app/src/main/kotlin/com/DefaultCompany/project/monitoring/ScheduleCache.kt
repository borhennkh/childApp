package com.DefaultCompany.project.monitoring

import android.content.Context
import org.json.JSONObject

/**
 * Local mirror of the global device-usage schedule the parent has configured.
 *
 * Refreshed every 30s by [com.DefaultCompany.project.service.MonitoringService]
 * from `GET /commands/schedule/<device_id>` and consulted on every accessibility
 * event by [com.DefaultCompany.project.service.BlockingAccessibilityService]
 * (independently of per-app limits).
 *
 * One row per device on the backend, so we store a single nullable
 * [ScheduleRule] object — not a map like [LimitsCache].
 */
data class ScheduleRule(
    val dailyMinutes: Int?,
    val allowedStartHour: Int?,
    val allowedEndHour: Int?,
    /** "all" / "weekdays" / "weekends" — matches the backend ScheduleScope enum. */
    val appliesTo: String,
) {
    /** A schedule with no daily cap and no allowed-hours window is inert;
     *  treat it as no schedule at all so enforcement can skip it cleanly. */
    fun isMeaningful(): Boolean =
        dailyMinutes != null ||
        (allowedStartHour != null && allowedEndHour != null)
}

object ScheduleCache {
    private const val PREF = "smartscreens_monitoring"
    private const val KEY_SCHEDULE = "schedule_json"

    private fun prefs(ctx: Context) =
        ctx.applicationContext.getSharedPreferences(PREF, Context.MODE_PRIVATE)

    /**
     * Replace the cache from the `{ schedule: {...} | null }` payload returned
     * by `GET /commands/schedule/<device_id>`. Passing `null` clears the
     * cache so a parent-side clear takes effect on the next tick.
     */
    fun replaceFromServer(context: Context, scheduleObject: JSONObject?) {
        val e = prefs(context).edit()
        if (scheduleObject == null) {
            e.remove(KEY_SCHEDULE)
        } else {
            e.putString(KEY_SCHEDULE, scheduleObject.toString())
        }
        e.apply()
    }

    /** Read the current schedule, or null when none is set or parsing fails. */
    fun getRule(context: Context): ScheduleRule? {
        val raw = prefs(context).getString(KEY_SCHEDULE, null) ?: return null
        return try {
            val o = JSONObject(raw)
            ScheduleRule(
                dailyMinutes     = o.optIntOrNull("daily_minutes"),
                allowedStartHour = o.optIntOrNull("allowed_start_hour"),
                allowedEndHour   = o.optIntOrNull("allowed_end_hour"),
                appliesTo        = o.optString("applies_to", "all"),
            ).takeIf { it.isMeaningful() }
        } catch (_: Exception) {
            null
        }
    }

    fun clear(context: Context) {
        prefs(context).edit().remove(KEY_SCHEDULE).apply()
    }

    private fun JSONObject.optIntOrNull(key: String): Int? {
        if (!has(key) || isNull(key)) return null
        return optInt(key, Int.MIN_VALUE).takeIf { it != Int.MIN_VALUE }
    }
}
