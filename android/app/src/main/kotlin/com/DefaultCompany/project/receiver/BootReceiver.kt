package com.DefaultCompany.project.receiver

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat
import com.DefaultCompany.project.monitoring.MonitoringPrefs
import com.DefaultCompany.project.service.MonitoringService

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (MonitoringPrefs.getDeviceId(context) == null) return
        val i = Intent(context, MonitoringService::class.java)
        ContextCompat.startForegroundService(context, i)
    }
}
