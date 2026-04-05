package com.DefaultCompany.project

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Matrix
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.util.Size
import android.view.View
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.DefaultCompany.project.core.ExerciseManager
import com.DefaultCompany.project.core.PoseProcessor
import com.DefaultCompany.project.exercises.base.BaseExercise
import com.DefaultCompany.project.exercises.jumpingjack.JumpingJackExercise
import com.DefaultCompany.project.exercises.squat.SquatExercise
import com.DefaultCompany.project.exercises.sumohighpull.SumoHighPullExercise
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarkerResult
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.platform.PlatformView
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * PlatformView: camera preview + MediaPipe PoseLandmarker + ExerciseManager.
 *
 * Phase A: poseQuality events (~1/sec)
 * Phase B: repCount events (on each counted rep)
 */
class PoseCameraView(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val eventSinkProvider: () -> EventChannel.EventSink?,
    exerciseId: String,
) : PlatformView, ExerciseManager.ExerciseManagerListener {

    companion object {
        private const val TAG = "PoseCameraView"
        private const val MODEL_ASSET = "pose_landmarker_lite.task"
        private const val EMIT_INTERVAL_MS = 1_000L
    }

    // ── Views ──────────────────────────────────────────────────────────────────
    private val previewView = PreviewView(context).apply {
        scaleType = PreviewView.ScaleType.FILL_CENTER
        // COMPATIBLE = TextureView: avoids SurfaceView Z-order punching through Flutter
        implementationMode = PreviewView.ImplementationMode.COMPATIBLE
    }

    // ── Camera + inference ─────────────────────────────────────────────────────
    private var poseLandmarker: PoseLandmarker? = null
    private var cameraProvider: ProcessCameraProvider? = null
    private val analysisExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    // ── Exercise engine ────────────────────────────────────────────────────────
    private val exerciseManager = ExerciseManager()

    // ── Throttle for poseQuality ───────────────────────────────────────────────
    private var lastEmitMs = 0L

    // ── Frame buffer reuse ─────────────────────────────────────────────────────
    private var scratchBuffer: ByteArray? = null

    // ── Init ───────────────────────────────────────────────────────────────────

    init {
        // Wire exercise engine
        exerciseManager.setListener(this)
        val exercise: BaseExercise = when (exerciseId) {
            "squat"          -> SquatExercise()
            "sumo_high_pull" -> SumoHighPullExercise()
            else             -> JumpingJackExercise()   // "jumping_jack" + fallback
        }
        exerciseManager.setActiveExercise(exercise)
        exerciseManager.resetCurrentExercise()
        Log.d(TAG, "PoseCameraView init exerciseId=$exerciseId → ${exercise.getName()}")

        initPoseLandmarker()
        startCamera()
    }

    // ── PlatformView ───────────────────────────────────────────────────────────

    override fun getView(): View = previewView

    override fun dispose() {
        try { cameraProvider?.unbindAll() } catch (e: Exception) { Log.e(TAG, "unbind: ${e.message}") }
        poseLandmarker?.close()
        poseLandmarker = null
        analysisExecutor.shutdown()
        Log.d(TAG, "PoseCameraView disposed")
    }

    // ── ExerciseManagerListener ────────────────────────────────────────────────

    override fun onRepCountUpdated(count: Int, exerciseName: String) {
        Log.i(TAG, "Rep counted: $count ($exerciseName)")
        mainHandler.post {
            eventSinkProvider()?.success(
                mapOf("type" to "repCount", "count" to count)
            )
        }
    }

    // Phase C stubs — not implemented yet
    override fun onStateChanged(state: BaseExercise.ExerciseState, details: String) {}
    override fun onValidationError(reason: String) {}
    override fun onExerciseComplete(totalReps: Int, duration: Long) {}
    override fun onExerciseChanged(exerciseName: String) {}

    // ── MediaPipe setup ────────────────────────────────────────────────────────

    private fun initPoseLandmarker() {
        try {
            val baseOptions = BaseOptions.builder().setModelAssetPath(MODEL_ASSET).build()
            val options = PoseLandmarker.PoseLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setResultListener { result, _ -> onPoseResult(result) }
                .setErrorListener { e -> Log.e(TAG, "MediaPipe error: $e") }
                .build()
            poseLandmarker = PoseLandmarker.createFromOptions(context, options)
            Log.d(TAG, "PoseLandmarker initialised")
        } catch (e: Exception) {
            Log.e(TAG, "PoseLandmarker init failed: ${e.message}")
        }
    }

    // ── CameraX setup ──────────────────────────────────────────────────────────

    private fun startCamera() {
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({
            try {
                cameraProvider = future.get()
                val selector = CameraSelector.Builder()
                    .requireLensFacing(CameraSelector.LENS_FACING_FRONT)
                    .build()

                val preview = Preview.Builder().build()
                preview.setSurfaceProvider(previewView.surfaceProvider)

                val analysis = ImageAnalysis.Builder()
                    .setTargetResolution(Size(320, 240))
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
                    .build()
                analysis.setAnalyzer(analysisExecutor) { imageProxy -> processFrame(imageProxy) }

                cameraProvider?.unbindAll()
                cameraProvider?.bindToLifecycle(lifecycleOwner, selector, preview, analysis)
                Log.d(TAG, "CameraX bound (front)")
            } catch (e: Exception) {
                Log.e(TAG, "CameraX setup failed: ${e.message}")
            }
        }, ContextCompat.getMainExecutor(context))
    }

    // ── Per-frame processing ───────────────────────────────────────────────────

    private fun processFrame(imageProxy: ImageProxy) {
        val landmarker = poseLandmarker ?: run { imageProxy.close(); return }
        val rotDegrees = imageProxy.imageInfo.rotationDegrees
        try {
            val raw = imageProxy.toRgbaBitmap() ?: run { imageProxy.close(); return }
            val matrix = Matrix().apply {
                postRotate(rotDegrees.toFloat())
                postScale(-1f, 1f, raw.width.toFloat(), raw.height.toFloat())
            }
            val bitmap = Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height, matrix, true)
            raw.recycle()
            landmarker.detectAsync(BitmapImageBuilder(bitmap).build(), SystemClock.uptimeMillis())
        } catch (e: Exception) {
            Log.e(TAG, "Frame error: ${e.message}")
        } finally {
            imageProxy.close()
        }
    }

    private fun ImageProxy.toRgbaBitmap(): Bitmap? {
        val plane = planes.firstOrNull() ?: return null
        val bytesPerRow = width * 4
        val src = plane.buffer.also { it.rewind() }
        val pixelBuf = if (plane.rowStride == bytesPerRow) {
            src
        } else {
            val needed = bytesPerRow * height
            val scratch = scratchBuffer?.takeIf { it.size == needed }
                ?: ByteArray(needed).also { scratchBuffer = it }
            for (row in 0 until height) {
                src.position(row * plane.rowStride)
                src.get(scratch, row * bytesPerRow, bytesPerRow)
            }
            java.nio.ByteBuffer.wrap(scratch)
        }
        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        pixelBuf.rewind()
        bmp.copyPixelsFromBuffer(pixelBuf)
        return bmp
    }

    // ── Pose result handler ────────────────────────────────────────────────────

    private fun onPoseResult(result: PoseLandmarkerResult) {
        // Feed every frame to exercise engine (no throttle needed — ExerciseManager
        // has its own cooldown per rep)
        val pose = PoseProcessor.processResult(result)
        if (pose != null) {
            exerciseManager.processPose(pose)
        }

        // Throttle poseQuality event to ~1/sec
        val now = SystemClock.uptimeMillis()
        if (now - lastEmitMs < EMIT_INTERVAL_MS) return
        lastEmitMs = now

        val quality = if (pose != null) PoseProcessor.getPoseQuality(pose) else 0f
        mainHandler.post {
            eventSinkProvider()?.success(
                mapOf("type" to "poseQuality", "quality" to quality.toDouble())
            )
        }
    }
}
