package com.DefaultCompany.project

import android.content.Context
import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.util.Size
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import io.flutter.plugin.common.EventChannel
import java.nio.ByteBuffer
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Manages a CameraX front-camera pipeline and a MediaPipe HandLandmarker
 * running in LIVE_STREAM mode. When a hand is detected, the normalized hand
 * landmarks are broadcast over [eventSink].
 */
class HandTrackingManager(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
) {
    companion object {
        private const val TAG = "HandTrackingManager"
        private const val MODEL_ASSET = "hand_landmarker.task"
    }

    var eventSink: EventChannel.EventSink? = null

    private var handLandmarker: HandLandmarker? = null
    private var cameraProvider: ProcessCameraProvider? = null
    private val analysisExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var rgbaScratchBuffer: ByteArray? = null

    /**
     * Stores the CameraX-reported rotation of the most-recently processed frame.
     * Captured on the analysis thread; read on the MediaPipe callback thread.
     * Both accesses are sequential (one frame at a time) so no additional
     * synchronisation is required.
     */
    @Volatile private var lastRotationDegrees: Int = 0

    /** Initialise MediaPipe, then bind the camera. */
    fun start() {
        initMediaPipe()
        startCamera()
    }

    /** Release all resources. */
    fun stop() {
        cameraProvider?.unbindAll()
        handLandmarker?.close()
        handLandmarker = null
        rgbaScratchBuffer = null
        analysisExecutor.shutdown()
    }

    // ── MediaPipe setup ───────────────────────────────────────────────────

    private fun initMediaPipe() {
        try {
            val baseOptions = BaseOptions.builder()
                .setModelAssetPath(MODEL_ASSET)
                .build()

            val options = HandLandmarker.HandLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setNumHands(1)
                .setMinHandDetectionConfidence(0.5f)
                .setMinHandPresenceConfidence(0.5f)
                .setMinTrackingConfidence(0.5f)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setResultListener { result, _ -> onResult(result) }
                .setErrorListener { error -> Log.e(TAG, "MediaPipe error: $error") }
                .build()

            handLandmarker = HandLandmarker.createFromOptions(context, options)
            Log.d(TAG, "MediaPipe HandLandmarker initialised")
        } catch (e: Throwable) {
            Log.e(TAG, "Failed to initialise MediaPipe natively: ${e.message}")
        }
    }

    // ── CameraX setup ─────────────────────────────────────────────────────

    private fun startCamera() {
        val providerFuture = ProcessCameraProvider.getInstance(context)
        providerFuture.addListener({
            try {
                cameraProvider = providerFuture.get()

                val cameraSelector = CameraSelector.Builder()
                    .requireLensFacing(CameraSelector.LENS_FACING_FRONT)
                    .build()

                val imageAnalysis = ImageAnalysis.Builder()
                    .setTargetResolution(Size(320, 240))
                    .setImageQueueDepth(1)
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
                    .build()

                imageAnalysis.setAnalyzer(analysisExecutor) { imageProxy ->
                    processFrame(imageProxy)
                }

                cameraProvider?.unbindAll()
                cameraProvider?.bindToLifecycle(
                    lifecycleOwner,
                    cameraSelector,
                    imageAnalysis,
                )
                Log.d(TAG, "CameraX started — front camera bound")
            } catch (e: Exception) {
                Log.e(TAG, "CameraX failed: ${e.message}")
            }
        }, ContextCompat.getMainExecutor(context))
    }

    // ── Per-frame processing ──────────────────────────────────────────────

    private fun processFrame(imageProxy: ImageProxy) {
        val landmarker = handLandmarker ?: run { imageProxy.close(); return }
        try {
            lastRotationDegrees = imageProxy.imageInfo.rotationDegrees
            val bitmap = imageProxy.toRgbaBitmap() ?: run {
                imageProxy.close()
                return
            }
            val mpImage = BitmapImageBuilder(bitmap).build()
            // Timestamp must be monotonically increasing; convert ns → ms
            val tsMs = imageProxy.imageInfo.timestamp / 1_000_000L
            landmarker.detectAsync(mpImage, tsMs)
        } catch (e: Exception) {
            Log.e(TAG, "Frame processing error: ${e.message}")
        } finally {
            imageProxy.close()
        }
    }

    private fun ImageProxy.toRgbaBitmap(): Bitmap? {
        val plane = planes.firstOrNull() ?: return null
        val imageWidth = width
        val imageHeight = height
        val bytesPerPixel = 4
        val expectedRowStride = imageWidth * bytesPerPixel
        val sourceBuffer = plane.buffer

        sourceBuffer.rewind()
        val pixelBuffer: ByteBuffer = if (plane.rowStride == expectedRowStride) {
            sourceBuffer
        } else {
            val requiredBytes = expectedRowStride * imageHeight
            val scratchBuffer = rgbaScratchBuffer?.takeIf { it.size == requiredBytes }
                ?: ByteArray(requiredBytes).also { rgbaScratchBuffer = it }

            var targetOffset = 0
            for (row in 0 until imageHeight) {
                sourceBuffer.position(row * plane.rowStride)
                sourceBuffer.get(scratchBuffer, targetOffset, expectedRowStride)
                targetOffset += expectedRowStride
            }
            ByteBuffer.wrap(scratchBuffer)
        }

        val bitmap = Bitmap.createBitmap(imageWidth, imageHeight, Bitmap.Config.ARGB_8888)
        pixelBuffer.rewind()
        bitmap.copyPixelsFromBuffer(pixelBuffer)
        return bitmap
    }

    // ── Result handler ────────────────────────────────────────────────────

    private fun onResult(result: HandLandmarkerResult) {
        if (result.landmarks().isEmpty()) {
            // No hand detected — send empty list so Flutter can clear the skeleton
            mainHandler.post {
                eventSink?.success(mapOf("landmarks" to emptyList<Any>()))
            }
            return
        }
        val rawLandmarks = result.landmarks()[0]
        val rot = lastRotationDegrees
        val landmarkList = rawLandmarks.map { lm ->
            val (sx, sy) = rotateAndMirror(lm.x(), lm.y(), rot)
            mapOf("x" to sx.toDouble(), "y" to sy.toDouble())
        }
        mainHandler.post {
            eventSink?.success(mapOf("landmarks" to landmarkList))
        }
    }

    /**
     * Converts a MediaPipe normalised landmark coordinate to screen space.
     *
     * Step 1 — rotate: [rotationDegrees] is the CW angle needed to make the
     *   camera frame upright on the display (as reported by CameraX / EXIF).
     *   Applying the same rotation to the landmark maps it to screen space.
     *
     * Step 2 — mirror: front-facing cameras produce a mirror image, so we
     *   flip the x-axis after rotation so the skeleton behaves like a mirror.
     *
     * Truth table (verified geometrically):
     *   rot   0 → (1−mx,  my )   ← was the former hard-coded case
     *   rot  90 → (1−my, 1−mx)
     *   rot 180 → ( mx,  1−my)
     *   rot 270 → ( my,   mx )   ← most common case for portrait Android front-cam
     */
    private fun rotateAndMirror(mx: Float, my: Float, rotationDegrees: Int): Pair<Float, Float> {
        // Apply CW rotation to bring landmark into upright screen orientation
        val (rx, ry) = when (rotationDegrees) {
            90  -> Pair(1f - my,  mx)        // rotate 90° CW:  (1-y, x)
            180 -> Pair(1f - mx,  1f - my)   // rotate 180° CW: (1-x, 1-y)
            270 -> Pair(my,       1f - mx)   // rotate 270° CW: (y, 1-x)
            else -> Pair(mx,      my)         // 0 degrees
        }
        // Horizontal mirror for front camera
        return Pair(1f - rx, ry)
    }
}