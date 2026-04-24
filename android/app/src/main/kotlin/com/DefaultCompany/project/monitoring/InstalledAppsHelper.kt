package com.DefaultCompany.project.monitoring

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.util.Base64
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream

object InstalledAppsHelper {

    /**
     * Returns every app visible in the device launcher (app drawer).
     * Each entry includes package_name, app_name, and icon (base64 PNG).
     * Result is sorted by app name.
     */
    fun getAppsAsJson(context: Context): JSONArray {
        val pm = context.packageManager
        val ownPkg = context.packageName

        val launcherIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val apps = pm.queryIntentActivities(launcherIntent, 0)
            .map { it.activityInfo }
            .filter { it.packageName != ownPkg }
            .distinctBy { it.packageName }
            .mapNotNull { ai ->
                try {
                    val appInfo = pm.getApplicationInfo(ai.packageName, 0)
                    val label = pm.getApplicationLabel(appInfo).toString()
                    val icon = pm.getApplicationIcon(ai.packageName)
                    Triple(label, ai.packageName, icon)
                } catch (_: Exception) { null }
            }
            .sortedBy { it.first }

        val arr = JSONArray()
        for ((appName, packageName, icon) in apps) {
            arr.put(
                JSONObject()
                    .put("package_name", packageName)
                    .put("app_name", appName)
                    .put("icon", drawableToBase64(icon))
            )
        }
        return arr
    }

    private fun drawableToBase64(drawable: Drawable): String {
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            // Scale down to 48x48 to keep payload small
            Bitmap.createScaledBitmap(drawable.bitmap, 48, 48, true)
        } else {
            val bmp = Bitmap.createBitmap(48, 48, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, 48, 48)
            drawable.draw(canvas)
            bmp
        }
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        return Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
    }
}
