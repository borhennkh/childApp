package com.DefaultCompany.project.service

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import com.DefaultCompany.project.monitoring.AppKiller
import com.DefaultCompany.project.monitoring.DjangoApi
import com.DefaultCompany.project.monitoring.LimitEnforcer
import com.DefaultCompany.project.monitoring.LimitsCache
import com.DefaultCompany.project.monitoring.MonitoringPrefs

/**
 * Sends user home when a blocked package gains foreground (needs user-enabled
 * accessibility).
 *
 * Two enforcement paths feed the same HOME bounce:
 *  1. Hard block (parent toggled the app to BLOCKED).
 *  2. Limit hit (allowed-hours window or daily-budget cap configured by
 *     parent in Layer 2). Evaluated against [LimitsCache] + [LimitEnforcer].
 */
class BlockingAccessibilityService : AccessibilityService() {

    // Debounce: track last blocked package + time to avoid hammering HOME
    private var lastBlockedPkg = ""
    private var lastBlockedAt = 0L

    companion object {
        // Exposed so the 30s MonitoringService tick can bounce the current
        // foreground app when a limit newly applies. Nulled out in onDestroy
        // so we never call into a dead service instance.
        @Volatile
        private var instance: BlockingAccessibilityService? = null

        /** Send the device home via whichever instance of this service is
         *  currently connected. Safe no-op when the service isn't running. */
        fun bounceHome() {
            instance?.performGlobalAction(GLOBAL_ACTION_HOME)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val e = event ?: return

        // Handle both window state changes and content changes for broader device support
        if (e.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            e.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) return

        val pkg = e.packageName?.toString() ?: return
        if (pkg.isBlank()) return
        if (AppKiller.isOurPackage(this, pkg)) return

        // Decide whether to bounce. Hard block wins; otherwise consult limits.
        // We compute a single "block reason" string so the upstream attempt
        // log can later distinguish parental blocks from limit-driven blocks,
        // and pick the best human-readable label from whichever store knows
        // about the package (parent-blocked store vs. limits store).
        val (reason: String, label: String) = when {
            MonitoringPrefs.isBlocked(this, pkg) ->
                "PARENT_BLOCKED" to MonitoringPrefs.appLabel(this, pkg)
            else -> {
                val rule = LimitsCache.getRule(this, pkg) ?: return
                when (val d = LimitEnforcer.evaluate(this, rule)) {
                    is LimitEnforcer.Decision.Allow -> return
                    is LimitEnforcer.Decision.Block -> d.code to rule.appName
                }
            }
        }

        // Debounce: don't fire more than once per 2 seconds for the same package
        val now = System.currentTimeMillis()
        if (pkg == lastBlockedPkg && now - lastBlockedAt < 2000) return
        lastBlockedPkg = pkg
        lastBlockedAt = now

        performGlobalAction(GLOBAL_ACTION_HOME)
        DjangoApi.reportBlockedAttemptBackground(this, pkg, label, reason)
    }

    override fun onInterrupt() {
        // no-op
    }
}
