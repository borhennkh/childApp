package com.DefaultCompany.project.monitoring

import android.content.Context
import org.json.JSONObject

/**
 * Native prefs for the monitoring layer (separate from FlutterSharedPreferences).
 */
object MonitoringPrefs {
    private const val PREF = "smartscreens_monitoring"
    private const val KEY_API_BASE = "api_base_url"
    private const val KEY_DEVICE_ID = "device_id"
    private const val KEY_BLOCKED = "blocked_packages"
    private const val KEY_LABELS = "blocked_labels_json"
    private const val KEY_LAST_USAGE_UPLOAD = "last_usage_upload_ms"

    private fun prefs(ctx: Context) =
        ctx.applicationContext.getSharedPreferences(PREF, Context.MODE_PRIVATE)

    fun saveSession(context: Context, apiBaseUrl: String, deviceId: String) {
        prefs(context).edit()
            .putString(KEY_API_BASE, apiBaseUrl.trimEnd('/'))
            .putString(KEY_DEVICE_ID, deviceId)
            .apply()
    }

    fun getApiBase(context: Context): String? = prefs(context).getString(KEY_API_BASE, null)

    fun getDeviceId(context: Context): String? = prefs(context).getString(KEY_DEVICE_ID, null)

    fun clearSession(context: Context) {
        prefs(context).edit().clear().apply()
    }

    fun isBlocked(context: Context, packageName: String): Boolean {
        val set = prefs(context).getStringSet(KEY_BLOCKED, emptySet()) ?: emptySet()
        return set.contains(packageName)
    }

    fun appLabel(context: Context, packageName: String): String {
        val raw = prefs(context).getString(KEY_LABELS, "{}") ?: "{}"
        return try {
            val o = JSONObject(raw)
            if (o.has(packageName)) o.getString(packageName) else packageName
        } catch (_: Exception) {
            packageName
        }
    }

    fun addBlocked(context: Context, packageName: String, appName: String) {
        val p = prefs(context)
        val cur = p.getStringSet(KEY_BLOCKED, emptySet())?.toMutableSet() ?: mutableSetOf()
        cur.add(packageName)
        p.edit().putStringSet(KEY_BLOCKED, cur.toSet()).apply()
        putLabel(p, packageName, appName.ifBlank { packageName })
    }

    fun removeBlocked(context: Context, packageName: String) {
        val p = prefs(context)
        val cur = p.getStringSet(KEY_BLOCKED, emptySet())?.toMutableSet() ?: mutableSetOf()
        cur.remove(packageName)
        p.edit().putStringSet(KEY_BLOCKED, cur.toSet()).apply()
        val raw = p.getString(KEY_LABELS, "{}") ?: "{}"
        try {
            val o = JSONObject(raw)
            o.remove(packageName)
            p.edit().putString(KEY_LABELS, o.toString()).apply()
        } catch (_: Exception) { /* ignore */ }
    }

    private fun putLabel(p: android.content.SharedPreferences, packageName: String, appName: String) {
        val raw = p.getString(KEY_LABELS, "{}") ?: "{}"
        try {
            val o = JSONObject(raw)
            o.put(packageName, appName)
            p.edit().putString(KEY_LABELS, o.toString()).apply()
        } catch (_: Exception) { /* ignore */ }
    }

    /** Replace local block list from GET /commands/blocked response. */
    fun replaceFromServerBlockedList(context: Context, blockedArray: org.json.JSONArray) {
        val pkgs = mutableSetOf<String>()
        val labels = JSONObject()
        for (i in 0 until blockedArray.length()) {
            val o = blockedArray.optJSONObject(i) ?: continue
            val pkg = o.optString("package_name", "")
            if (pkg.isEmpty()) continue
            pkgs.add(pkg)
            labels.put(pkg, o.optString("app_name", pkg))
        }
        val p = prefs(context)
        p.edit()
            .putStringSet(KEY_BLOCKED, pkgs)
            .putString(KEY_LABELS, labels.toString())
            .apply()
    }

    fun blockedPackageList(context: Context): List<String> {
        val set = prefs(context).getStringSet(KEY_BLOCKED, emptySet()) ?: emptySet()
        return set.toList()
    }

    fun lastUsageUploadMs(context: Context): Long =
        prefs(context).getLong(KEY_LAST_USAGE_UPLOAD, 0L)

    fun setLastUsageUploadMs(context: Context, t: Long) {
        prefs(context).edit().putLong(KEY_LAST_USAGE_UPLOAD, t).apply()
    }
}
