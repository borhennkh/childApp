package com.DefaultCompany.project.monitoring

import android.app.ActivityManager
import android.content.Context

object AppKiller {
    fun killPackage(context: Context, packageName: String) {
        try {
            val am = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                am.killBackgroundProcesses(packageName)
            } else {
                @Suppress("DEPRECATION")
                am.restartPackage(packageName)
            }
        } catch (_: Exception) { /* ignore */ }
    }

    fun isOurPackage(context: Context, packageName: String): Boolean {
        return packageName == context.packageName
    }
}
