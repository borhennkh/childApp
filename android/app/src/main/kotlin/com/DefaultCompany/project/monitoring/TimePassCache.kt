package com.DefaultCompany.project.monitoring

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * Local mirror of the child's active time-passes (Stars-for-app-time purchases
 * the parent has approved).
 *
 * Refreshed every 30s by [com.DefaultCompany.project.service.MonitoringService]
 * from `GET /api/v2/gamification/timepass/active/<device_id>` and consulted on
 * every accessibility event by [LimitEnforcer] / [ScheduleEnforcer] so an app
 * the kid has paid to unlock is not bounced by per-app limits or the device
 * schedule while the pass is live.
 *
 * Stored as a JSON object keyed by package name with the expiry epoch-ms so a
 * single-package lookup during an accessibility event is O(1) and the expiry
 * comparison happens against the local clock (no extra server round-trip).
 */
object TimePassCache {
    private const val PREF = "smartscreens_monitoring"
    private const val KEY_PASSES = "timepass_active_json"

    private fun prefs(ctx: Context) =
        ctx.applicationContext.getSharedPreferences(PREF, Context.MODE_PRIVATE)

    /** Replace the cache from `GET /v2/gamification/timepass/active/<device_id>` payload.
     *
     *  Expected `passesArray` element shape:
     *    { "package_name": "com.x", "expires_at": "2026-..ISO..", "minutes": 60 }
     *
     *  Expired entries are dropped here so the consulting code does not have
     *  to filter on read.
     */
    fun replaceFromServer(context: Context, passesArray: JSONArray) {
        val obj = JSONObject()
        val now = System.currentTimeMillis()
        for (i in 0 until passesArray.length()) {
            val o = passesArray.optJSONObject(i) ?: continue
            val pkg = o.optString("package_name", "")
            if (pkg.isEmpty()) continue
            val expiresMs = parseIsoToEpochMs(o.optString("expires_at", ""))
                ?: continue
            if (expiresMs <= now) continue
            obj.put(pkg, expiresMs)
        }
        prefs(context).edit()
            .putString(KEY_PASSES, obj.toString())
            .apply()
    }

    /** True iff [packageName] currently has a live pass.
     *
     *  Uses the local clock against the cached expiry — no network call. */
    fun hasActivePass(
        context: Context,
        packageName: String,
        nowMs: Long = System.currentTimeMillis(),
    ): Boolean {
        val raw = prefs(context).getString(KEY_PASSES, "{}") ?: "{}"
        return try {
            val root = JSONObject(raw)
            val expiresMs = root.optLong(packageName, 0L)
            expiresMs > nowMs
        } catch (_: Exception) {
            false
        }
    }

    fun clear(context: Context) {
        prefs(context).edit().remove(KEY_PASSES).apply()
    }

    // ISO-8601 instant parsing without pulling in java.time.* shims for older
    // SDKs — manual but correct for the Django DRF format
    // "2026-05-31T13:42:17.123456+00:00".
    private fun parseIsoToEpochMs(iso: String): Long? {
        if (iso.isEmpty()) return null
        return try {
            // Trim fractional seconds beyond 3 digits + map +00:00 → Z for SDF.
            val normalised = iso
                .replace(Regex("(\\.[0-9]{3})[0-9]+"), "$1")
                .replace("+00:00", "Z")
            val sdf = java.text.SimpleDateFormat(
                if (normalised.contains('.')) "yyyy-MM-dd'T'HH:mm:ss.SSSXXX"
                else "yyyy-MM-dd'T'HH:mm:ssXXX",
                java.util.Locale.US,
            ).apply { timeZone = java.util.TimeZone.getTimeZone("UTC") }
            sdf.parse(normalised)?.time
        } catch (_: Exception) {
            null
        }
    }
}
