package com.DefaultCompany.project

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CONTROL_CHANNEL = "magic_draw/control"
        private const val COORD_CHANNEL   = "magic_draw/coordinates"
    }

    private var handTrackingManager: HandTrackingManager? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── EventChannel: streams normalised fingertip coordinates ──────────
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, COORD_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, sink: EventChannel.EventSink) {
                    handTrackingManager?.eventSink = sink
                }
                override fun onCancel(args: Any?) {
                    handTrackingManager?.eventSink = null
                }
            })

        // ── MethodChannel: start / stop the tracking pipeline ───────────────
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
    }

    override fun onDestroy() {
        handTrackingManager?.stop()
        super.onDestroy()
    }
}

