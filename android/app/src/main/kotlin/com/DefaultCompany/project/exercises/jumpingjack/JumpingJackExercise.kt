package com.DefaultCompany.project.exercises.jumpingjack

import android.util.Log
import com.DefaultCompany.project.exercises.base.BaseExercise
import com.DefaultCompany.project.models.NormalizedPose
import com.DefaultCompany.project.models.PoseLandmark
import kotlin.math.abs

class JumpingJackExercise : BaseExercise() {

    companion object {
        private const val TAG = "JumpingJackExercise"
        private const val ARM_OPEN_ANGLE    = 120f
        private const val ARM_CLOSED_ANGLE  = 80f
        private const val LEGS_OPEN_RATIO   = 0.5f
        private const val LEGS_CLOSED_RATIO = 0.6f
        private const val MIN_TORSO_LENGTH  = 0.06f
        private const val COOLDOWN_MS       = 400L
    }

    private enum class JackPhase { CLOSED, OPEN }

    private var currentPhase = JackPhase.CLOSED
    private var lastRepTime: Long = 0L
    private var lastLogTime: Long = 0L

    override fun processPose(pose: NormalizedPose) {
        val leftShoulder = pose.getLandmark(PoseLandmark.LEFT_SHOULDER)
        val leftHip      = pose.getLandmark(PoseLandmark.LEFT_HIP)
        val leftWrist    = pose.getLandmark(PoseLandmark.LEFT_WRIST)
        val leftAnkle    = pose.getLandmark(PoseLandmark.LEFT_ANKLE)
        val rightAnkle   = pose.getLandmark(PoseLandmark.RIGHT_ANKLE)

        if (leftShoulder == null || leftHip == null || leftWrist == null ||
            leftAnkle == null || rightAnkle == null) return

        val torsoLength = pose.calculateDistance(PoseLandmark.LEFT_SHOULDER, PoseLandmark.LEFT_HIP)
        if (torsoLength < MIN_TORSO_LENGTH) return

        val armAngle = pose.calculateAngle(
            PoseLandmark.LEFT_HIP, PoseLandmark.LEFT_SHOULDER, PoseLandmark.LEFT_WRIST
        )
        val legSpread       = abs(leftAnkle.x() - rightAnkle.x())
        val normalizedSpread = legSpread / torsoLength

        val armsOpen   = armAngle > ARM_OPEN_ANGLE
        val armsClosed = armAngle < ARM_CLOSED_ANGLE
        val legsOpen   = normalizedSpread > LEGS_OPEN_RATIO
        val legsClosed = normalizedSpread < LEGS_CLOSED_RATIO

        val now = System.currentTimeMillis()
        if (now - lastLogTime > 1000L) {
            Log.d(TAG, "Arm: ${"%.0f".format(armAngle)}° Legs: ${"%.2f".format(normalizedSpread)} Phase: $currentPhase")
            lastLogTime = now
        }

        when (currentPhase) {
            JackPhase.CLOSED -> {
                currentState = ExerciseState.READY
                if (armsOpen && legsOpen) {
                    currentPhase = JackPhase.OPEN
                    currentState = ExerciseState.IN_PROGRESS
                }
            }
            JackPhase.OPEN -> {
                currentState = ExerciseState.IN_PROGRESS
                if (armsClosed && legsClosed) {
                    if (now - lastRepTime > COOLDOWN_MS || lastRepTime == 0L) {
                        repCount++
                        lastRepTime = now
                        currentState = ExerciseState.COMPLETED
                        Log.i(TAG, "JUMPING JACK counted! Total: $repCount")
                        notifyRepCountUpdated()
                        notifyStateChanged("Rep completed!")
                    }
                    currentPhase = JackPhase.CLOSED
                    currentState = ExerciseState.READY
                }
            }
        }
    }

    override fun reset() {
        repCount = 0
        currentPhase = JackPhase.CLOSED
        currentState = ExerciseState.IDLE
        lastRepTime = 0L
        lastLogTime = 0L
        startTime = System.currentTimeMillis()
    }

    override fun getName(): String = "Jumping Jack"
    override fun getDescription(): String = "Jump with arms and legs out, then back in."
    override fun isPoseValid(pose: NormalizedPose): Pair<Boolean, String> {
        val torso = pose.calculateDistance(PoseLandmark.LEFT_SHOULDER, PoseLandmark.LEFT_HIP)
        return if (torso < MIN_TORSO_LENGTH) Pair(false, "Step back from camera.") else Pair(true, "Ready!")
    }
}
