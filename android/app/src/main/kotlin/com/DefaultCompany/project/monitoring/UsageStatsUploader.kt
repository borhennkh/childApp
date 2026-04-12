package com.DefaultCompany.project.monitoring

import android.app.usage.UsageStats
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.PackageManager
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

object UsageStatsUploader {
    fun buildTodayPayload(context: Context, deviceId: String): JSONObject? {
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return null

        val cal = Calendar.getInstance()
        val dayStart = cal.clone() as Calendar
        dayStart.set(Calendar.HOUR_OF_DAY, 0)
        dayStart.set(Calendar.MINUTE, 0)
        dayStart.set(Calendar.SECOND, 0)
        dayStart.set(Calendar.MILLISECOND, 0)
        val start = dayStart.timeInMillis
        val end = System.currentTimeMillis()

        val rawStats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)
            ?: return null

        val merged = rawStats.groupBy { it.packageName }.mapValues { (_, list) ->
            list.maxByOrNull { it.totalTimeInForeground }!!
        }

        val pm = context.packageManager
        val apps = JSONArray()
        var total = 0L

        for (s in merged.values) {
            val t = s.totalTimeInForeground
            if (t <= 0L) continue
            total += t
            val pkg = s.packageName
            val label = try {
                val ai = pm.getApplicationInfo(pkg, 0)
                pm.getApplicationLabel(ai).toString()
            } catch (_: Exception) {
                pkg
            }
            apps.put(
                JSONObject()
                    .put("package_name", pkg)
                    .put("app_name", label)
                    .put("time_in_foreground", t)
                    .put("last_time_used", s.lastTimeUsed),
            )
        }

        val dateStr = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(cal.time)

        return JSONObject()
            .put("device_id", deviceId)
            .put("date", dateStr)
            .put("total_screen_time", total)
            .put("apps", apps)
    }
}
