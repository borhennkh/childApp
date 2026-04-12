package com.DefaultCompany.project.monitoring

import android.content.Context
import android.util.Log
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.TimeUnit

object DjangoApi {
    private const val TAG = "DjangoApi"
    private val JSON = "application/json; charset=utf-8".toMediaType()

    private val client = OkHttpClient.Builder()
        .connectTimeout(20, TimeUnit.SECONDS)
        .readTimeout(20, TimeUnit.SECONDS)
        .writeTimeout(20, TimeUnit.SECONDS)
        .build()

    private fun base(ctx: Context): String? = MonitoringPrefs.getApiBase(ctx)

    private fun deviceId(ctx: Context): String? = MonitoringPrefs.getDeviceId(ctx)

    fun fetchPendingCommands(context: Context): JSONArray {
        val b = base(context) ?: return JSONArray()
        val did = deviceId(context) ?: return JSONArray()
        val url = "$b/commands/pending?device_id=${java.net.URLEncoder.encode(did, Charsets.UTF_8.name())}"
        val req = Request.Builder().url(url).get().build()
        return try {
            client.newCall(req).execute().use { resp ->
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
            client.newCall(req).execute().use { it.isSuccessful }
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
            .toString()
            .toRequestBody(JSON)
        val req = Request.Builder().url("$b/start/update-status").post(body).build()
        return try {
            client.newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "updateDeviceStatus: $e")
            false
        }
    }

    fun fetchBlockedAppsArray(context: Context): JSONArray {
        val b = base(context) ?: return JSONArray()
        val did = deviceId(context) ?: return JSONArray()
        val url = "$b/commands/blocked?device_id=${java.net.URLEncoder.encode(did, Charsets.UTF_8.name())}"
        val req = Request.Builder().url(url).get().build()
        return try {
            client.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return JSONArray()
                val raw = resp.body?.string() ?: return JSONArray()
                JSONObject(raw).optJSONArray("blocked_apps") ?: JSONArray()
            }
        } catch (e: Exception) {
            Log.w(TAG, "fetchBlockedAppsArray: $e")
            JSONArray()
        }
    }

    fun postAppUsage(context: Context, payload: JSONObject): Boolean {
        val b = base(context) ?: return false
        val body = payload.toString().toRequestBody(JSON)
        val req = Request.Builder().url("$b/reports/app-usage").post(body).build()
        return try {
            client.newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "postAppUsage: $e")
            false
        }
    }

    fun postBlockedAttempt(context: Context, packageName: String, appName: String): Boolean {
        val b = base(context) ?: return false
        val did = deviceId(context) ?: return false
        val body = JSONObject()
            .put("device_id", did)
            .put("package_name", packageName)
            .put("app_name", appName)
            .put("timestamp", System.currentTimeMillis())
            .put("reason", "PARENT_BLOCKED")
            .toString()
            .toRequestBody(JSON)
        val req = Request.Builder().url("$b/reports/blocked-attempt").post(body).build()
        return try {
            client.newCall(req).execute().use { it.isSuccessful }
        } catch (e: Exception) {
            Log.w(TAG, "postBlockedAttempt: $e")
            false
        }
    }

    fun reportBlockedAttemptBackground(context: Context, packageName: String, appName: String) {
        Thread {
            postBlockedAttempt(context.applicationContext, packageName, appName)
        }.start()
    }
}
