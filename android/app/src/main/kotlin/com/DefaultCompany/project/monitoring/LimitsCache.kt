package com.DefaultCompany.project.monitoring

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * Local mirror of the per-app usage limits the parent has configured.
 *
 * Refreshed every 30s by [com.DefaultCompany.project.service.MonitoringService]
 * from `GET /commands/limits/<device_id>` and consulted on every accessibility
 * event by [com.DefaultCompany.project.service.BlockingAccessibilityService].
 *
 * Stored as a JSON object keyed by package name so single-package lookup
 * during an accessibility event is O(1) without needing to deserialize the
 * whole list (we still parse the JSON, but it's a single-key access).
 */
data class LimitRule(
    val packageName: String,
    val appName: String,
    val dailyMinutes: Int?,
    val allowedStartHour: Int?,
    val allowedEndHour: Int?,
) {
    /** A rule with neither a budget nor an hour window is inert; treat it
     *  as no rule at all so enforcement can skip it cleanly. */
    fun isMeaningful(): Boolean =
        dailyMinutes != null || allowedStartHour != null || allowedEndHour != null
}

object LimitsCache {
    private const val PREF = "smartscreens_monitoring"
    private const val KEY_LIMITS = "limits_json"

    private fun prefs(ctx: Context) =
        ctx.applicationContext.getSharedPreferences(PREF, Context.MODE_PRIVATE)

    /** Replace the cache from `GET /commands/limits/<device_id>` payload. */
    fun replaceFromServer(context: Context, limitsArray: JSONArray) {
        val obj = JSONObject()
        for (i in 0 until limitsArray.length()) {
            val o = limitsArray.optJSONObject(i) ?: continue
            val pkg = o.optString("package_name", "")
            if (pkg.isEmpty()) continue
            obj.put(pkg, o)
        }
        prefs(context).edit()
            .putString(KEY_LIMITS, obj.toString())
            .apply()
    }

    fun getRule(context: Context, packageName: String): LimitRule? {
        val raw = prefs(context).getString(KEY_LIMITS, "{}") ?: "{}"
        return try {
            val root = JSONObject(raw)
            val o = root.optJSONObject(packageName) ?: return null
            parse(packageName, o)
        } catch (_: Exception) {
            null
        }
    }

    fun allRules(context: Context): List<LimitRule> {
        val raw = prefs(context).getString(KEY_LIMITS, "{}") ?: "{}"
        return try {
            val root = JSONObject(raw)
            val out = mutableListOf<LimitRule>()
            val keys = root.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val o = root.optJSONObject(k) ?: continue
                out += parse(k, o)
            }
            out
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun clear(context: Context) {
        prefs(context).edit().remove(KEY_LIMITS).apply()
    }

    private fun parse(pkg: String, o: JSONObject): LimitRule = LimitRule(
        packageName = pkg,
        appName = o.optString("app_name", pkg),
        dailyMinutes = o.optIntOrNull("daily_minutes"),
        allowedStartHour = o.optIntOrNull("allowed_start_hour"),
        allowedEndHour = o.optIntOrNull("allowed_end_hour"),
    )

    private fun JSONObject.optIntOrNull(key: String): Int? {
        if (!has(key) || isNull(key)) return null
        return optInt(key, Int.MIN_VALUE).takeIf { it != Int.MIN_VALUE }
    }
}
