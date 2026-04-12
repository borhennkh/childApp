package com.DefaultCompany.project.service

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import com.DefaultCompany.project.monitoring.AppKiller
import com.DefaultCompany.project.monitoring.DjangoApi
import com.DefaultCompany.project.monitoring.MonitoringPrefs

/**
 * Sends user home when a blocked package gains foreground (needs user-enabled accessibility).
 */
class BlockingAccessibilityService : AccessibilityService() {

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val e = event ?: return
        if (e.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = e.packageName?.toString() ?: return
        if (AppKiller.isOurPackage(this, pkg)) return
        if (!MonitoringPrefs.isBlocked(this, pkg)) return
        performGlobalAction(GLOBAL_ACTION_HOME)
        val label = MonitoringPrefs.appLabel(this, pkg)
        DjangoApi.reportBlockedAttemptBackground(this, pkg, label)
    }

    override fun onInterrupt() {
        // no-op
    }
}
