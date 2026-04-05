package com.DefaultCompany.project.core

import com.DefaultCompany.project.models.NormalizedPose
import com.DefaultCompany.project.models.PoseLandmark
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarkerResult

object PoseProcessor {

    fun processResult(result: PoseLandmarkerResult): NormalizedPose? {
        if (result.landmarks().isEmpty()) return null
        val landmarks = result.landmarks()[0]

        val landmarkMap = mutableMapOf<PoseLandmark,
            com.google.mediapipe.tasks.components.containers.NormalizedLandmark>()

        PoseLandmark.values().forEach { poseLandmark ->
            if (poseLandmark.index < landmarks.size) {
                landmarkMap[poseLandmark] = landmarks[poseLandmark.index]
            }
        }

        return NormalizedPose(landmarks = landmarkMap, timestamp = result.timestampMs())
    }

    fun getPoseQuality(pose: NormalizedPose): Float {
        val keyLandmarks = listOf(
            PoseLandmark.LEFT_SHOULDER, PoseLandmark.RIGHT_SHOULDER,
            PoseLandmark.LEFT_HIP,      PoseLandmark.RIGHT_HIP,
            PoseLandmark.LEFT_KNEE,     PoseLandmark.RIGHT_KNEE,
        )
        val visibilities = keyLandmarks.mapNotNull { lm ->
            pose.getLandmark(lm)?.visibility()?.orElse(0f)
        }
        return if (visibilities.isEmpty()) 0f else visibilities.average().toFloat()
    }
}
