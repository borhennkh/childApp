package com.DefaultCompany.project.monitoring

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

object UsageStatsUploader {

    /**
     * Known system/infrastructure packages that add noise to screen-time reports.
     * Launchers are excluded dynamically below (covers every ROM).
     */
    private val SYSTEM_SKIP = setOf(
        "android",
        "com.android.systemui",
        "com.android.settings",
        "com.android.launcher",
        "com.android.launcher2",
        "com.android.launcher3",
        "com.google.android.apps.nexuslauncher",   // Pixel Launcher
        "com.google.android.packageinstaller",
        "com.android.packageinstaller",
        "com.android.inputmethod.latin",
        "com.google.android.inputmethod.latin",
        "com.samsung.android.honeyboard",           // Samsung keyboard
        "com.android.server.telecom",
        "com.android.phone",
        "com.android.providers.media",
        "com.google.android.gms",                   // Play Services
        // Screen-time monitors — they log time but are not user apps
        "com.google.android.apps.wellbeing",        // Digital Wellbeing (Pixel / AOSP emulator)
        "com.samsung.android.forest",               // Samsung Digital Wellbeing
        "com.oneplus.brickmode",                    // OnePlus Wellbeing
        "com.miui.screentime",                      // MIUI Screen Time
    )

    fun buildTodayPayload(context: Context, deviceId: String): JSONObject? {
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return null

        // Build today midnight → now
        val cal = Calendar.getInstance()
        val dayStart = (cal.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val start = dayStart.timeInMillis
        val now   = System.currentTimeMillis()

        // ── Event-based calculation ─────────────────────────────────────────
        // queryEvents(start, end) gives ONLY events in [start, end] — no
        // bucket bleed-over. This is what Digital Wellbeing uses internally.
        val dailyStats = buildDailyStatsFromEvents(usm, start, now)
        if (dailyStats.isEmpty()) return null

        val pm     = context.packageManager
        val ownPkg = context.packageName

        // Dynamically resolve all launcher packages on this ROM
        val launcherPkgs: Set<String> = try {
            val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            pm.queryIntentActivities(homeIntent, 0)
                .map { it.activityInfo.packageName }
                .toSet()
        } catch (_: Exception) { emptySet() }

        // Single source of truth: which packages count as "user screen time"?
        // Both the daily total AND the hourly breakdown must use this set so
        // the hero number and the chart can never disagree (issue: hourly bars
        // visible while total shows 0 because system/launcher time leaked into
        // hourly only).
        val includedPkgs: Set<String> = dailyStats.entries.asSequence()
            .filter { (pkg, stats) ->
                stats.timeMs >= 30_000L &&   // ignore < 30 s  (touch/unlock noise)
                pkg != ownPkg &&             // exclude SmartScreens itself
                pkg !in SYSTEM_SKIP &&       // exclude known system packages
                pkg !in launcherPkgs         // exclude any HOME launcher
            }
            .map { it.key }
            .toSet()

        val apps     = JSONArray()
        var total    = 0L
        var firstUse = Long.MAX_VALUE
        var lastUse  = 0L

        for ((pkg, stats) in dailyStats) {
            if (pkg !in includedPkgs) continue

            total += stats.timeMs
            if (stats.firstStartMs in 1 until firstUse) firstUse = stats.firstStartMs
            if (stats.lastEndMs > lastUse) lastUse = stats.lastEndMs

            val appInfo = try { pm.getApplicationInfo(pkg, 0) } catch (_: Exception) { null }
            val label = try {
                if (appInfo != null) pm.getApplicationLabel(appInfo).toString() else pkg
            } catch (_: Exception) { pkg }
            val androidCategory = appInfo?.category  // -1 when undefined (API 26+)

            val obj = JSONObject()
                .put("package_name", pkg)
                .put("app_name", label)
                .put("time_in_foreground", stats.timeMs)
                .put("session_count", stats.sessionCount)
                .put("longest_session_ms", stats.longestSessionMs)
            if (androidCategory != null && androidCategory >= 0) {
                obj.put("android_category", androidCategory)
            }
            apps.put(obj)
        }

        val dateStr = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(cal.time)
        val hourlyBreakdown = buildHourlyBreakdown(usm, start, includedPkgs)

        val payload = JSONObject()
            .put("device_id", deviceId)
            .put("date", dateStr)
            .put("total_screen_time", total)
            .put("apps", apps)
            .put("hourly_breakdown", hourlyBreakdown)
        // "Moments" bookends: today's first foreground start and last
        // foreground end across qualifying packages. Hour + minute precision,
        // so the parent sees "First 7:12a · Last 10:48p" rather than just
        // hour granularity.
        if (firstUse != Long.MAX_VALUE) {
            payload.put("first_use_ts", firstUse)
            payload.put("last_use_ts", lastUse)
        }
        return payload
    }

    /**
     * Computes total foreground time per hour (0–23) for today by re-running
     * the event-based calculator over each 1-hour window.
     *
     * Only packages in [includedPkgs] contribute — keeping the hourly chart
     * consistent with the filtered daily total.
     *
     * Also emits the single **top package** (most ms) inside each hour so the
     * backend can resolve its category and the parent UI can color each bar
     * by what dominated that hour. `top_pkg` is absent when the hour had no
     * qualifying usage.
     */
    private fun buildHourlyBreakdown(
        usm: UsageStatsManager,
        dayStart: Long,
        includedPkgs: Set<String>,
    ): JSONArray {
        val now    = System.currentTimeMillis()
        val result = JSONArray()
        for (h in 0..23) {
            val hStart = dayStart + h * 3_600_000L
            if (hStart >= now) break          // don't report future hours
            val hEnd   = minOf(hStart + 3_600_000L, now)
            val usage  = buildUsageFromEvents(usm, hStart, hEnd)

            var hourMs = 0L
            var topPkg: String? = null
            var topMs = 0L
            for ((pkg, ms) in usage) {
                if (pkg !in includedPkgs) continue
                hourMs += ms
                if (ms > topMs) {
                    topMs = ms
                    topPkg = pkg
                }
            }
            val obj = JSONObject()
                .put("hour", h)
                .put("time_ms", hourMs)
            if (topPkg != null) obj.put("top_pkg", topPkg)
            result.put(obj)
        }
        return result
    }

    // ── Private helpers ────────────────────────────────────────────────────

    data class PackageDailyStats(
        val timeMs: Long,
        val sessionCount: Int,
        val longestSessionMs: Long,
        val firstStartMs: Long,   // epoch ms of first session start; 0 if none
        val lastEndMs: Long,      // epoch ms of last session end; 0 if none
    )

    /**
     * Daily-pass variant of [buildUsageFromEvents] that also tracks per-package
     * session count and longest single session. A "session" opens when the
     * package's foreground activity count goes 0→1 and closes when it returns
     * to 0 (or at [end] if still open). Multi-activity transitions inside a
     * single app do not inflate the count.
     */
    private fun buildDailyStatsFromEvents(
        usm: UsageStatsManager,
        start: Long,
        end: Long,
    ): Map<String, PackageDailyStats> {
        val events      = usm.queryEvents(start, end) ?: return emptyMap()
        val event       = UsageEvents.Event()
        val total       = mutableMapOf<String, Long>()
        val sessions    = mutableMapOf<String, Int>()
        val longest     = mutableMapOf<String, Long>()
        val firstStart  = mutableMapOf<String, Long>()
        val lastEnd     = mutableMapOf<String, Long>()
        val activeCount = mutableMapOf<String, Int>()
        val resumeTime  = mutableMapOf<String, Long>()

        fun closeSession(pkg: String, started: Long, stopped: Long) {
            val duration = stopped - started
            if (duration <= 0) return
            total[pkg]    = (total[pkg] ?: 0L) + duration
            sessions[pkg] = (sessions[pkg] ?: 0) + 1
            if (duration > (longest[pkg] ?: 0L)) longest[pkg] = duration
            val prevFirst = firstStart[pkg]
            if (prevFirst == null || started < prevFirst) firstStart[pkg] = started
            if (stopped > (lastEnd[pkg] ?: 0L)) lastEnd[pkg] = stopped
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND -> {
                    val count = activeCount.getOrDefault(pkg, 0)
                    if (count == 0) resumeTime[pkg] = event.timeStamp
                    activeCount[pkg] = count + 1
                }
                UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                    val count = activeCount.getOrDefault(pkg, 0)
                    if (count <= 0) continue
                    val newCount = count - 1
                    activeCount[pkg] = newCount
                    if (newCount == 0) {
                        val started = resumeTime.remove(pkg) ?: continue
                        closeSession(pkg, started, event.timeStamp)
                    }
                }
            }
        }

        // Still-open sessions at query end: close them at [end].
        for ((pkg, started) in resumeTime) {
            closeSession(pkg, started, end)
        }

        val all = total.keys + sessions.keys
        return all.associateWith { pkg ->
            PackageDailyStats(
                timeMs = total[pkg] ?: 0L,
                sessionCount = sessions[pkg] ?: 0,
                longestSessionMs = longest[pkg] ?: 0L,
                firstStartMs = firstStart[pkg] ?: 0L,
                lastEndMs = lastEnd[pkg] ?: 0L,
            )
        }
    }

    /**
     * Replays ACTIVITY_RESUMED (type=1) / ACTIVITY_PAUSED (type=2) events to
     * compute exact foreground milliseconds per package within [start, end].
     *
     * On API 29+, MOVE_TO_FOREGROUND/BACKGROUND were replaced by
     * ACTIVITY_RESUMED/PAUSED, which fire **per activity**, not per package.
     * A multi-screen app (e.g. Flutter navigating between routes) fires
     * RESUMED for the new screen before firing PAUSED for the old one, so a
     * simple "record last timestamp on RESUMED, diff on PAUSED" approach
     * overwrites the real start time and loses most of the session.
     *
     * Fix: reference-count active activities per package.
     *  - count 0→1 on RESUMED  →  record session start
     *  - count 1→0 on PAUSED   →  accumulate elapsed time
     */
    private fun buildUsageFromEvents(
        usm: UsageStatsManager,
        start: Long,
        end: Long,
    ): Map<String, Long> {
        val events      = usm.queryEvents(start, end) ?: return emptyMap()
        val event       = UsageEvents.Event()
        val usage       = mutableMapOf<String, Long>()  // pkg → accumulated ms
        val activeCount = mutableMapOf<String, Int>()   // pkg → # activities in foreground
        val resumeTime  = mutableMapOf<String, Long>()  // pkg → when count first hit 1

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND -> {
                    val count = activeCount.getOrDefault(pkg, 0)
                    if (count == 0) resumeTime[pkg] = event.timeStamp  // package just entered fg
                    activeCount[pkg] = count + 1
                }
                UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                    val count = activeCount.getOrDefault(pkg, 0)
                    if (count <= 0) continue
                    val newCount = count - 1
                    activeCount[pkg] = newCount
                    if (newCount == 0) {   // last activity left foreground → accumulate
                        val started = resumeTime.remove(pkg) ?: continue
                        usage[pkg] = (usage[pkg] ?: 0L) + (event.timeStamp - started)
                    }
                }
            }
        }

        // Packages still in foreground at query time
        for ((pkg, started) in resumeTime) {
            usage[pkg] = (usage[pkg] ?: 0L) + (end - started)
        }

        return usage
    }
}
