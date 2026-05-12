package com.DefaultCompany.project

import android.app.AppOpsManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import android.text.TextUtils
import com.DefaultCompany.project.monitoring.AppKiller
import com.DefaultCompany.project.monitoring.MonitoringPrefs
import com.DefaultCompany.project.service.MonitoringService
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        // Existing hand-tracking channels (magic draw feature)
        private const val CONTROL_CHANNEL = "magic_draw/control"
        private const val COORD_CHANNEL   = "magic_draw/coordinates"

        // Fitness / pose detection channel (Phase A+)
        private const val FITNESS_EVENTS_CHANNEL = "com.smartscreens/fitness_events"
        private const val FITNESS_VIEW_TYPE      = "pose_camera_view"

        private const val MONITORING_CHANNEL = "com.smartscreens/monitoring"
    }

    private var handTrackingManager: HandTrackingManager? = null

    // EventSink set when Flutter is listening to fitness_events
    private var fitnessEventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── Existing: hand-tracking EventChannel ────────────────────────────
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, COORD_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, sink: EventChannel.EventSink) {
                    handTrackingManager?.eventSink = sink
                }
                override fun onCancel(args: Any?) {
                    handTrackingManager?.eventSink = null
                }
            })

        // ── Existing: hand-tracking MethodChannel ────────────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONTROL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val manager = HandTrackingManager(this, this)
                        handTrackingManager = manager
                        manager.start()
                        result.success(null)
                    }
                    "stop" -> {
                        handTrackingManager?.stop()
                        handTrackingManager = null
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // ── Fitness: EventChannel for pose quality events ─────────────────────
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, FITNESS_EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, sink: EventChannel.EventSink) {
                    fitnessEventSink = sink
                }
                override fun onCancel(args: Any?) {
                    fitnessEventSink = null
                }
            })

        // ── Fitness: PlatformView factory for pose camera ─────────────────────
        flutterEngine.platformViewsController.registry
            .registerViewFactory(
                FITNESS_VIEW_TYPE,
                PoseCameraViewFactory(this) { fitnessEventSink }
            )

        // Parental control: foreground polling + local block list (Flutter bridge)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MONITORING_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startMonitoring" -> {
                        val api = call.argument<String>("apiBaseUrl") ?: ""
                        val deviceId = call.argument<String>("deviceId") ?: ""
                        if (api.isEmpty() || deviceId.isEmpty()) {
                            result.error("bad_args", "apiBaseUrl and deviceId required", null)
                            return@setMethodCallHandler
                        }
                        MonitoringPrefs.saveSession(this, api, deviceId)
                        ContextCompat.startForegroundService(
                            this,
                            Intent(this, MonitoringService::class.java),
                        )
                        result.success(null)
                    }
                    "stopMonitoring" -> {
                        stopService(Intent(this, MonitoringService::class.java))
                        MonitoringPrefs.clearSession(this)
                        result.success(null)
                    }
                    "blockApp" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        val name = call.argument<String>("appName") ?: pkg
                        MonitoringPrefs.addBlocked(this, pkg, name)
                        if (pkg.isNotEmpty() && !AppKiller.isOurPackage(this, pkg)) {
                            AppKiller.killPackage(this, pkg)
                        }
                        result.success(null)
                    }
                    "unblockApp" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        MonitoringPrefs.removeBlocked(this, pkg)
                        result.success(null)
                    }
                    "getBlockedApps" -> {
                        result.success(MonitoringPrefs.blockedPackageList(this))
                    }
                    "checkUsageAccess" -> {
                        val appOps = getSystemService(APP_OPS_SERVICE) as AppOpsManager
                        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            appOps.unsafeCheckOpNoThrow(
                                AppOpsManager.OPSTR_GET_USAGE_STATS,
                                Process.myUid(),
                                packageName,
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            appOps.checkOpNoThrow(
                                AppOpsManager.OPSTR_GET_USAGE_STATS,
                                Process.myUid(),
                                packageName,
                            )
                        }
                        result.success(mode == AppOpsManager.MODE_ALLOWED)
                    }
                    "openUsageAccessSettings" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    }
                    "checkAccessibilityEnabled" -> {
                        val serviceId =
                            "$packageName/com.DefaultCompany.project.service.BlockingAccessibilityService"
                        val enabled = Settings.Secure.getString(
                            contentResolver,
                            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
                        ) ?: ""
                        val splitter = TextUtils.SimpleStringSplitter(':')
                        splitter.setString(enabled)
                        var found = false
                        while (splitter.hasNext()) {
                            if (splitter.next().equals(serviceId, ignoreCase = true)) {
                                found = true
                                break
                            }
                        }
                        result.success(found)
                    }
                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(null)
                    }
                    "checkBatteryOptimizationIgnored" -> {
                        val ignored = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val pm = getSystemService(POWER_SERVICE) as PowerManager
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            // Doze didn't exist pre-M, so we're "ignored" by default.
                            true
                        }
                        result.success(ignored)
                    }
                    "requestBatteryOptimizationExemption" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            // Direct per-app dialog. Requires the
                            // REQUEST_IGNORE_BATTERY_OPTIMIZATIONS permission in
                            // the manifest — already declared.
                            val direct = Intent(
                                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                Uri.parse("package:$packageName"),
                            )
                            try {
                                startActivity(direct)
                            } catch (_: Exception) {
                                // Some OEMs block the direct intent; fall back
                                // to the full whitelist settings screen.
                                try {
                                    startActivity(
                                        Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                                    )
                                } catch (_: Exception) {
                                    // Last resort: the app details page.
                                    startActivity(
                                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                            .setData(Uri.parse("package:$packageName"))
                                    )
                                }
                            }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        handTrackingManager?.stop()
        super.onDestroy()
    }
}
