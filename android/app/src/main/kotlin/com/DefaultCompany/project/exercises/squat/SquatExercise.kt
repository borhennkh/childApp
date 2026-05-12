package com.DefaultCompany.project.exercises.squat

import android.util.Log
import com.DefaultCompany.project.exercises.base.BaseExercise
import com.DefaultCompany.project.models.NormalizedPose
import com.DefaultCompany.project.models.PoseLandmark
import kotlin.math.sqrt
import kotlin.math.pow

class SquatExercise : BaseExercise() {

    companion object {
        private const val TAG = "SquatExercise"
        private const val DOWN_ENTER       = 135f
        private const val BOTTOM_ENTER     = 95f
        private const val BOTTOM_EXIT      = 105f
        private const val UP_ENTER         = 160f
        private const val MIN_VALID_ANGLE  = 40f
        private const val MAX_VALID_ANGLE  = 180f
        private const val MIN_VISIBILITY   = 0.5f
        private const val MIN_TORSO_LENGTH = 0.08f
        private const val COOLDOWN_MS      = 700L
    }

    private enum class SquatState { READY, DOWN, BOTTOM, UP }

    private var currentSquatState = SquatState.READY
    private var lastSquatTime: Long = 0L

    override fun processPose(pose: NormalizedPose) {
        val leftHip    = pose.getLandmark(PoseLandmark.LEFT_HIP)
        val leftKnee   = pose.getLandmark(PoseLandmark.LEFT_KNEE)
        val leftAnkle  = pose.getLandmark(PoseLandmark.LEFT_ANKLE)
        val rightHip   = pose.getLandmark(PoseLandmark.RIGHT_HIP)
        val rightKnee  = pose.getLandmark(PoseLandmark.RIGHT_KNEE)
        val rightAnkle = pose.getLandmark(PoseLandmark.RIGHT_ANKLE)

        val leftLegVisible = leftHip != null && leftKnee != null && leftAnkle != null &&
            leftHip.visibility().orElse(0f)   > MIN_VISIBILITY &&
            leftKnee.visibility().orElse(0f)  > MIN_VISIBILITY &&
            leftAnkle.visibility().orElse(0f) > MIN_VISIBILITY

        val rightLegVisible = rightHip != null && rightKnee != null && rightAnkle != null &&
            rightHip.visibility().orElse(0f)   > MIN_VISIBILITY &&
            rightKnee.visibility().orElse(0f)  > MIN_VISIBILITY &&
            rightAnkle.visibility().orElse(0f) > MIN_VISIBILITY

        if (!leftLegVisible && !rightLegVisible) {
            if (currentSquatState != SquatState.READY) currentSquatState = SquatState.READY
            return
        }

        val leftShoulder = pose.getLandmark(PoseLandmark.LEFT_SHOULDER)
        if (leftShoulder == null || leftHip == null) return

        val torsoLength = sqrt(
            (leftShoulder.x() - leftHip.x()).toDouble().pow(2.0) +
            (leftShoulder.y() - leftHip.y()).toDouble().pow(2.0)
        ).toFloat()
        if (torsoLength < MIN_TORSO_LENGTH) { currentSquatState = SquatState.READY; return }

        val kneeAngle = if (leftLegVisible)
            pose.calculateAngle(PoseLandmark.LEFT_HIP,  PoseLandmark.LEFT_KNEE,  PoseLandmark.LEFT_ANKLE)
        else
            pose.calculateAngle(PoseLandmark.RIGHT_HIP, PoseLandmark.RIGHT_KNEE, PoseLandmark.RIGHT_ANKLE)

        if (kneeAngle < MIN_VALID_ANGLE || kneeAngle > MAX_VALID_ANGLE) return

        val leftWrist    = pose.getLandmark(PoseLandmark.LEFT_WRIST)
        val rightWrist   = pose.getLandmark(PoseLandmark.RIGHT_WRIST)
        val rightShoulder = pose.getLandmark(PoseLandmark.RIGHT_SHOULDER)
        var armPositionValid = true
        if (leftWrist != null && rightWrist != null && leftShoulder != null && rightShoulder != null) {
            val shoulderWidth = Math.abs(leftShoulder.x() - rightShoulder.x())
            val wristSpread   = Math.abs(leftWrist.x()    - rightWrist.x())
            if (wristSpread > shoulderWidth * 1.8f) armPositionValid = false
        }

        Log.d(TAG, "Angle: ${"%.0f".format(kneeAngle)}° State: $currentSquatState Arms OK: $armPositionValid")

        val now = System.currentTimeMillis()
        when (currentSquatState) {
            SquatState.READY -> {
                currentState = ExerciseState.READY
                if (kneeAngle < DOWN_ENTER && armPositionValid) {
                    currentSquatState = SquatState.DOWN
                    currentState = ExerciseState.IN_PROGRESS
                }
            }
            SquatState.DOWN -> {
                currentState = ExerciseState.IN_PROGRESS
                when {
                    kneeAngle < BOTTOM_ENTER -> currentSquatState = SquatState.BOTTOM
                    kneeAngle > UP_ENTER     -> { currentSquatState = SquatState.READY; currentState = ExerciseState.READY }
                }
            }
            SquatState.BOTTOM -> {
                currentState = ExerciseState.IN_PROGRESS
                if (kneeAngle > BOTTOM_EXIT) currentSquatState = SquatState.UP
            }
            SquatState.UP -> {
                currentState = ExerciseState.IN_PROGRESS
                if (kneeAngle > UP_ENTER && armPositionValid) {
                    if (now - lastSquatTime > COOLDOWN_MS || lastSquatTime == 0L) {
                        currentSquatState = SquatState.READY
                        repCount++
                        lastSquatTime = now
                        currentState = ExerciseState.COMPLETED
                        Log.i(TAG, "SQUAT counted! Total: $repCount")
                        notifyRepCountUpdated()
                        notifyStateChanged("Rep completed!")
                        currentState = ExerciseState.READY
                    } else {
                        currentSquatState = SquatState.READY
                        currentState = ExerciseState.READY
                    }
                } else if (kneeAngle > UP_ENTER) {
                    currentSquatState = SquatState.READY
                    currentState = ExerciseState.READY
                }
            }
        }
    }

    override fun reset() {
        repCount = 0
        currentSquatState = SquatState.READY
        currentState = ExerciseState.IDLE
        lastSquatTime = 0L
        startTime = System.currentTimeMillis()
    }

    override fun getName(): String = "Air Squat"
    override fun getDescription(): String = "Squat down and stand back up."
    override fun isPoseValid(pose: NormalizedPose): Pair<Boolean, String> {
        val torso = pose.calculateDistance(PoseLandmark.LEFT_SHOULDER, PoseLandmark.LEFT_HIP)
        return if (torso < 0.1f) Pair(false, "Step back from camera.") else Pair(true, "Ready!")
    }
}
