package com.DefaultCompany.project.receiver

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.DefaultCompany.project.monitoring.DjangoApi
import com.DefaultCompany.project.monitoring.MonitoringPrefs

/**
 * Fires when the user installs or uninstalls any app.
 * Pushes the updated installed-app list to Django so the parent
 * always sees the real apps on the child device.
 */
class PackageChangeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_PACKAGE_ADDED && action != Intent.ACTION_PACKAGE_REMOVED) return
        // Only push if this device is registered (paired)
        if (MonitoringPrefs.getDeviceId(context) == null) return
        DjangoApi.pushInstalledAppsBackground(context)
    }
}
