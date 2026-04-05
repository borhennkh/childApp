package com.DefaultCompany.project

import android.content.Context
import androidx.lifecycle.LifecycleOwner
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class PoseCameraViewFactory(
    private val lifecycleOwner: LifecycleOwner,
    private val eventSinkProvider: () -> EventChannel.EventSink?,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val params = args as? Map<*, *>
        val exerciseId = params?.get("exerciseId") as? String ?: "jumping_jack"
        return PoseCameraView(context, lifecycleOwner, eventSinkProvider, exerciseId)
    }
}
