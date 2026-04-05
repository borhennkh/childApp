package com.DefaultCompany.project.models

import com.google.mediapipe.tasks.components.containers.NormalizedLandmark
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.pow
import kotlin.math.sqrt

data class NormalizedPose(
    val landmarks: Map<PoseLandmark, NormalizedLandmark>,
    val timestamp: Long,
) {
    fun calculateAngle(pointA: PoseLandmark, vertex: PoseLandmark, pointC: PoseLandmark): Float {
        val a = landmarks[pointA] ?: return 0f
        val b = landmarks[vertex]  ?: return 0f
        val c = landmarks[pointC]  ?: return 0f

        val radians = atan2((c.y() - b.y()).toDouble(), (c.x() - b.x()).toDouble()) -
                      atan2((a.y() - b.y()).toDouble(), (a.x() - b.x()).toDouble())
        var angle = abs(radians * 180.0 / Math.PI)
        if (angle > 180.0) angle = 360.0 - angle
        return angle.toFloat()
    }

    fun calculateDistance(point1: PoseLandmark, point2: PoseLandmark): Float {
        val p1 = landmarks[point1] ?: return 0f
        val p2 = landmarks[point2] ?: return 0f
        return sqrt(
            (p1.x() - p2.x()).toDouble().pow(2.0) +
            (p1.y() - p2.y()).toDouble().pow(2.0)
        ).toFloat()
    }

    fun getLandmark(landmark: PoseLandmark): NormalizedLandmark? = landmarks[landmark]
}

enum class PoseLandmark(val index: Int) {
    NOSE(0),
    LEFT_EYE_INNER(1), LEFT_EYE(2), LEFT_EYE_OUTER(3),
    RIGHT_EYE_INNER(4), RIGHT_EYE(5), RIGHT_EYE_OUTER(6),
    LEFT_EAR(7), RIGHT_EAR(8),
    MOUTH_LEFT(9), MOUTH_RIGHT(10),
    LEFT_SHOULDER(11), RIGHT_SHOULDER(12),
    LEFT_ELBOW(13), RIGHT_ELBOW(14),
    LEFT_WRIST(15), RIGHT_WRIST(16),
    LEFT_PINKY(17), RIGHT_PINKY(18),
    LEFT_INDEX(19), RIGHT_INDEX(20),
    LEFT_THUMB(21), RIGHT_THUMB(22),
    LEFT_HIP(23), RIGHT_HIP(24),
    LEFT_KNEE(25), RIGHT_KNEE(26),
    LEFT_ANKLE(27), RIGHT_ANKLE(28),
    LEFT_HEEL(29), RIGHT_HEEL(30),
    LEFT_FOOT_INDEX(31), RIGHT_FOOT_INDEX(32),
}
