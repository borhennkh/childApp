package com.DefaultCompany.project.monitoring

import android.app.AppOpsManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import android.text.TextUtils
import android.util.Log
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.TimeUnit
import android.content.pm.ApplicationInfo
import java.security.SecureRandom
import java.security.cert.X509Certificate
import javax.net.ssl.SSLContext
import javax.net.ssl.TrustManager
import javax.net.ssl.X509TrustManager

object DjangoApi {
    private const val TAG = "DjangoApi"
    private val JSON = "application/json; charset=utf-8".toMediaType()

    // Cached OkHttp client. On debug / LAN builds it trusts the API gateway's
    // self-signed TLS certificate, mirroring dev_http_overrides.dart on the
    // Flutter side. Without this every native upload (app list, usage, status,
    // command polling) fails the TLS handshake against the self-signed gateway
    // and is silently swallowed. The relaxed trust is NEVER active in release
    // builds (gated on the app's debuggable flag).
    @Volatile private var cachedClient: OkHttpClient? = null

    private fun client(ctx: Context): OkHttpClient {
        cachedClient?.let { return it }
        return synchronized(this) {
            cachedClient ?: buildClient(ctx.applicationContext).also { cachedClient = it }
        }
    }

    private fun buildClient(ctx: Context): OkHttpClient {
        val builder = OkHttpClient.Builder()
            .connectTimeout(20, TimeUnit.SECONDS)
            .readTimeout(20, TimeUnit.SECONDS)
            .writeTimeout(20, TimeUnit.SECONDS)

        val debuggable = (ctx.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (debuggable) {
            try {
                val trustAll = arrayOf<TrustManager>(object : X509TrustManager {
                    override fun checkClientTrusted(chain: Array<out X509Certificate>?, authType: String?) {}
                    override fun checkServerTrusted(chain: Array<out X509Certificate>?, authType: String?) {}
                    override fun getAcceptedIssuers(): Array<X509Certificate> = emptyArray()
                })
                val sslContext = SSLContext.getInstance("TLS")
                sslContext.init(null, trustAll, SecureRandom())
                builder.sslSocketFactory(sslContext.socketFactory, trustAll[0] as X509TrustManager)
                builder.hostnameVerifier { _, _ -> true }
            } catch (e: Exception) {
                Log.w(TAG, "dev TLS trust-all setup failed: $e")
            }
        }
        return builder.build()
    }

    private fun base(ctx: Context): String? = MonitoringPrefs.getApiBase(ctx)

    private fun deviceId(ctx: Context): String? = MonitoringPrefs.getDeviceId(ctx)

    fun fetchPendingCommands(context: Context): JSONArray {
        val b = base(context) ?: return JSONArray()
        val did = deviceId(context) ?: return JSONArray()
        val url = "$b/commands/pending?device_id=${java.net.URLEncoder.encode(did, Charsets.UTF_8.name())}"
        val req = Request.Builder().url(url).get().build()
        return try {
            client(context).newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return JSONArray()
                val body = resp.body?.string() ?: return JSONArray()
                val root = JSONObject(body)
                root.optJSONArray("commands") ?: JSONArray()
            }
        } catch (e: Exception) {
            Log.w(TAG, "fetchPendingCommands: $e")
            JSONArray()
        }
    }

    fun postCommandStatus(context: Context, commandId: String, status: String): Boolean {
        val b = base(context) ?: return false
        val body = JSONObject()
            .put("command_id", commandId)
            .put("status", status)
            .toString()
            .toRequestBody(JSON)
        val req = Request.Builder().url("$b/commands/status").post(body).build()
        return try {
            client(context).newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "postCommandStatus: $e")
            false
        }
    }

    fun updateDeviceStatus(context: Context): Boolean {
        val b = base(context) ?: return false
        val did = deviceId(context) ?: return false
        val body = JSONObject()
            .put("device_id", did)
            .put("is_online", true)
            .put("usage_access_granted", hasUsageAccess(context))
            .put("accessibility_enabled", isAccessibilityEnabled(context))
            .put("battery_ignored", isBatteryOptimizationIgnored(context))
            .toString()
            .toRequestBody(JSON)
        val req = Request.Builder().url("$b/start/update-status").post(body).build()
        return try {
            client(context).newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "updateDeviceStatus: $e")
            false
        }
    }

    // ── Permission probes ──────────────────────────────────────────────────
    // Mirror the same checks MainActivity does for Flutter, but callable from
    // the background service so the heartbeat can report them.

    private fun hasUsageAccess(ctx: Context): Boolean {
        val appOps = ctx.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
            ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                ctx.packageName,
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                ctx.packageName,
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun isAccessibilityEnabled(ctx: Context): Boolean {
        val serviceId =
            "${ctx.packageName}/com.DefaultCompany.project.service.BlockingAccessibilityService"
        val enabled = Settings.Secure.getString(
            ctx.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabled)
        while (splitter.hasNext()) {
            if (splitter.next().equals(serviceId, ignoreCase = true)) return true
        }
        return false
    }

    private fun isBatteryOptimizationIgnored(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = ctx.getSystemService(Context.POWER_SERVICE) as? PowerManager
            ?: return false
        return pm.isIgnoringBatteryOptimizations(ctx.packageName)
    }

    fun fetchBlockedAppsArray(context: Context): JSONArray {
        val b = base(context) ?: return JSONArray()
        val did = deviceId(context) ?: return JSONArray()
        val url = "$b/commands/blocked?device_id=${java.net.URLEncoder.encode(did, Charsets.UTF_8.name())}"
        val req = Request.Builder().url(url).get().build()
        return try {
            client(context).newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return JSONArray()
                val raw = resp.body?.string() ?: return JSONArray()
                JSONObject(raw).optJSONArray("blocked_apps") ?: JSONArray()
            }
        } catch (e: Exception) {
            Log.w(TAG, "fetchBlockedAppsArray: $e")
            JSONArray()
        }
    }

    /** GET /commands/schedule/<device_id>. Returns the active global device
     *  schedule (one row per device) configured by the parent (US-21), used
     *  to drive whole-device enforcement. Returns `null` when no schedule is
     *  set so [ScheduleCache] can clear itself. */
    fun fetchDeviceSchedule(context: Context): JSONObject? {
        val b = base(context) ?: return null
        val did = deviceId(context) ?: return null
        val url = "$b/commands/schedule/${java.net.URLEncoder.encode(did, Charsets.UTF_8.name())}"
        val req = Request.Builder().url(url).get().build()
        return try {
            client(context).newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return null
                val raw = resp.body?.string() ?: return null
                // Backend wraps the payload as { "schedule": {...} | null }
                JSONObject(raw).optJSONObject("schedule")
            }
        } catch (e: Exception) {
            Log.w(TAG, "fetchDeviceSchedule: $e")
            null
        }
    }

    /** GET /v2/gamification/timepass/active/<device_id>. Returns the kid's
     *  active Stars-for-app-time purchases (parent-approved, not yet expired)
     *  so [LimitEnforcer] / [ScheduleEnforcer] / [BlockingAccessibilityService]
     *  can let those apps through until the pass expires. */
    fun fetchActiveTimePasses(context: Context): JSONArray {
        val b = base(context) ?: return JSONArray()
        val did = deviceId(context) ?: return JSONArray()
        val url = "$b/v2/gamification/timepass/active/${java.net.URLEncoder.encode(did, Charsets.UTF_8.name())}"
        val req = Request.Builder().url(url).get().build()
        return try {
            client(context).newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return JSONArray()
                val raw = resp.body?.string() ?: return JSONArray()
                JSONObject(raw).optJSONArray("passes") ?: JSONArray()
            }
        } catch (e: Exception) {
            Log.w(TAG, "fetchActiveTimePasses: $e")
            JSONArray()
        }
    }

    /** GET /commands/limits/<device_id>. Returns the active per-app limits
     *  configured by the parent (Layer 2), used to drive LIMITED enforcement. */
    fun fetchLimitsArray(context: Context): JSONArray {
        val b = base(context) ?: return JSONArray()
        val did = deviceId(context) ?: return JSONArray()
        val url = "$b/commands/limits/${java.net.URLEncoder.encode(did, Charsets.UTF_8.name())}"
        val req = Request.Builder().url(url).get().build()
        return try {
            client(context).newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return JSONArray()
                val raw = resp.body?.string() ?: return JSONArray()
                JSONObject(raw).optJSONArray("limits") ?: JSONArray()
            }
        } catch (e: Exception) {
            Log.w(TAG, "fetchLimitsArray: $e")
            JSONArray()
        }
    }

    /** Variant of postBlockedAttempt that lets the caller pass a richer reason
     *  code (e.g. DAILY_BUDGET_REACHED, OUTSIDE_ALLOWED_HOURS) so the parent
     *  side can later distinguish parental blocks from limit-driven blocks. */
    fun postBlockedAttempt(
        context: Context,
        packageName: String,
        appName: String,
        reason: String,
    ): Boolean {
        val b = base(context) ?: return false
        val did = deviceId(context) ?: return false
        val body = JSONObject()
            .put("device_id", did)
            .put("package_name", packageName)
            .put("app_name", appName)
            .put("timestamp", System.currentTimeMillis())
            .put("reason", reason)
            .toString()
            .toRequestBody(JSON)
        val req = Request.Builder().url("$b/reports/blocked-attempt").post(body).build()
        return try {
            client(context).newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "postBlockedAttempt(reason=$reason): $e")
            false
        }
    }

    fun reportBlockedAttemptBackground(
        context: Context,
        packageName: String,
        appName: String,
        reason: String,
    ) {
        Thread {
            postBlockedAttempt(context.applicationContext, packageName, appName, reason)
        }.start()
    }

    fun postAppUsage(context: Context, payload: JSONObject): Boolean {
        val b = base(context) ?: return false
        val body = payload.toString().toRequestBody(JSON)
        val req = Request.Builder().url("$b/reports/app-usage").post(body).build()
        return try {
            client(context).newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "postAppUsage: $e")
            false
        }
    }

    fun pushInstalledApps(context: Context, apps: org.json.JSONArray): Boolean {
        val b = base(context) ?: return false
        val did = deviceId(context) ?: return false
        val body = JSONObject()
            .put("apps", apps)
            .toString()
            .toRequestBody(JSON)
        val req = Request.Builder().url("$b/start/apps/$did").post(body).build()
        return try {
            client(context).newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "pushInstalledApps: $e")
            false
        }
    }

    fun pushInstalledAppsBackground(context: Context) {
        Thread {
            val apps = InstalledAppsHelper.getAppsAsJson(context.applicationContext)
            pushInstalledApps(context.applicationContext, apps)
        }.start()
    }
}
