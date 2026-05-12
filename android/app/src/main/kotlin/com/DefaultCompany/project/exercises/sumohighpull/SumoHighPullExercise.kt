package com.DefaultCompany.project.exercises.sumohighpull

import android.util.Log
import com.DefaultCompany.project.exercises.base.BaseExercise
import com.DefaultCompany.project.models.NormalizedPose
import com.DefaultCompany.project.models.PoseLandmark

class SumoHighPullExercise : BaseExercise() {

    companion object {
        private const val TAG = "SumoHighPullExercise"
        private const val SQUAT_DOWN_TRIGGER  = 140f
        private const val STAND_UP            = 160f
        private const val MIN_VALID_KNEE_ANGLE = 30f
        private const val ARM_DOWN            = 50f
        private const val PULL_TRIGGER        = 55f
        private const val FULL_PULL           = 65f
        private const val MAX_VALID_KNEE_ANGLE = 180f
        private const val MIN_VISIBILITY      = 0.5f
        private const val MIN_TORSO_LENGTH    = 0.06f
        private const val COOLDOWN_MS         = 700L
    }

    private enum class SumoPhase { READY, SQUAT_DOWN, PULL_UP, RETURN }

    private var currentPhase    = SumoPhase.READY
    private var lastRepTime:  Long = 0L
    private var lastLogTime:  Long = 0L
    private var returnStartTime: Long = 0L

    override fun processPose(pose: NormalizedPose) {
        val leftHip    = pose.getLandmark(PoseLandmark.LEFT_HIP)
        val leftKnee   = pose.getLandmark(PoseLandmark.LEFT_KNEE)
        val leftAnkle  = pose.getLandmark(PoseLandmark.LEFT_ANKLE)
        val rightHip   = pose.getLandmark(PoseLandmark.RIGHT_HIP)
        val rightKnee  = pose.getLandmark(PoseLandmark.RIGHT_KNEE)
        val rightAnkle = pose.getLandmark(PoseLandmark.RIGHT_ANKLE)
        val leftShoulder  = pose.getLandmark(PoseLandmark.LEFT_SHOULDER)
        val rightShoulder = pose.getLandmark(PoseLandmark.RIGHT_SHOULDER)
        val leftElbow  = pose.getLandmark(PoseLandmark.LEFT_ELBOW)
        val rightElbow = pose.getLandmark(PoseLandmark.RIGHT_ELBOW)

        val leftLegVisible = leftHip != null && leftKnee != null && leftAnkle != null &&
            leftHip.visibility().orElse(0f) > MIN_VISIBILITY &&
            leftKnee.visibility().orElse(0f) > MIN_VISIBILITY &&
            leftAnkle.visibility().orElse(0f) > MIN_VISIBILITY

        val rightLegVisible = rightHip != null && rightKnee != null && rightAnkle != null &&
            rightHip.visibility().orElse(0f) > MIN_VISIBILITY &&
            rightKnee.visibility().orElse(0f) > MIN_VISIBILITY &&
            rightAnkle.visibility().orElse(0f) > MIN_VISIBILITY

        val leftArmVisible = leftShoulder != null && leftElbow != null && leftHip != null &&
            leftShoulder.visibility().orElse(0f) > MIN_VISIBILITY &&
            leftElbow.visibility().orElse(0f) > MIN_VISIBILITY

        val rightArmVisible = rightShoulder != null && rightElbow != null && rightHip != null &&
            rightShoulder.visibility().orElse(0f) > MIN_VISIBILITY &&
            rightElbow.visibility().orElse(0f) > MIN_VISIBILITY

        if ((!leftLegVisible && !rightLegVisible) || (!leftArmVisible && !rightArmVisible)) return

        val torsoLength = if (leftShoulder != null && leftHip != null)
            pose.calculateDistance(PoseLandmark.LEFT_SHOULDER, PoseLandmark.LEFT_HIP)
        else
            pose.calculateDistance(PoseLandmark.RIGHT_SHOULDER, PoseLandmark.RIGHT_HIP)
        if (torsoLength < MIN_TORSO_LENGTH) return

        val kneeAngle = if (leftLegVisible)
            pose.calculateAngle(PoseLandmark.LEFT_HIP,  PoseLandmark.LEFT_KNEE,  PoseLandmark.LEFT_ANKLE)
        else
            pose.calculateAngle(PoseLandmark.RIGHT_HIP, PoseLandmark.RIGHT_KNEE, PoseLandmark.RIGHT_ANKLE)

        if (kneeAngle < MIN_VALID_KNEE_ANGLE || kneeAngle > MAX_VALID_KNEE_ANGLE) return

        val shoulderAngle = if (leftArmVisible)
            pose.calculateAngle(PoseLandmark.LEFT_HIP,  PoseLandmark.LEFT_SHOULDER,  PoseLandmark.LEFT_ELBOW)
        else
            pose.calculateAngle(PoseLandmark.RIGHT_HIP, PoseLandmark.RIGHT_SHOULDER, PoseLandmark.RIGHT_ELBOW)

        val elbowAboveShoulder = if (leftArmVisible)
            leftElbow!!.y() < leftShoulder!!.y()
        else
            rightElbow!!.y() < rightShoulder!!.y()

        val now = System.currentTimeMillis()
        if (now - lastLogTime > 1000L) {
            Log.d(TAG, "Knee: ${"%.0f".format(kneeAngle)}° Shoulder: ${"%.0f".format(shoulderAngle)}° Phase: $currentPhase")
            lastLogTime = now
        }

        when (currentPhase) {
            SumoPhase.READY -> {
                currentState = ExerciseState.READY
                if (kneeAngle < SQUAT_DOWN_TRIGGER) {
                    currentPhase = SumoPhase.SQUAT_DOWN
                    currentState = ExerciseState.IN_PROGRESS
                }
            }
            SumoPhase.SQUAT_DOWN -> {
                currentState = ExerciseState.IN_PROGRESS
                when {
                    kneeAngle > STAND_UP && shoulderAngle > PULL_TRIGGER -> currentPhase = SumoPhase.PULL_UP
                    kneeAngle > STAND_UP && shoulderAngle < ARM_DOWN     -> { currentPhase = SumoPhase.READY; currentState = ExerciseState.READY }
                }
            }
            SumoPhase.PULL_UP -> {
                currentState = ExerciseState.IN_PROGRESS
                when {
                    shoulderAngle > FULL_PULL && elbowAboveShoulder -> {
                        currentPhase = SumoPhase.RETURN
                        returnStartTime = now
                    }
                    shoulderAngle < ARM_DOWN && kneeAngle < SQUAT_DOWN_TRIGGER -> {
                        currentPhase = SumoPhase.READY; currentState = ExerciseState.READY
                    }
                }
            }
            SumoPhase.RETURN -> {
                currentState = ExerciseState.IN_PROGRESS
                if (now - returnStartTime > 2000L) {
                    currentPhase = SumoPhase.READY; currentState = ExerciseState.READY; return
                }
                if (kneeAngle < SQUAT_DOWN_TRIGGER && shoulderAngle < ARM_DOWN) {
                    if (now - lastRepTime > COOLDOWN_MS || lastRepTime == 0L) {
                        repCount++
                        lastRepTime = now
                        currentState = ExerciseState.COMPLETED
                        Log.i(TAG, "SUMO HIGH PULL counted! Total: $repCount")
                        notifyRepCountUpdated()
                        notifyStateChanged("Rep completed!")
                    }
                    currentPhase = SumoPhase.READY
                    currentState = ExerciseState.READY
                }
            }
        }
    }

    override fun reset() {
        repCount = 0
        currentPhase = SumoPhase.READY
        currentState = ExerciseState.IDLE
        lastRepTime = 0L
        lastLogTime = 0L
        returnStartTime = 0L
        startTime = System.currentTimeMillis()
    }

    override fun getName(): String = "Sumo High Pull"
    override fun getDescription(): String = "Squat wide, stand and pull elbows up."
    override fun isPoseValid(pose: NormalizedPose): Pair<Boolean, String> {
        val torso = pose.calculateDistance(PoseLandmark.LEFT_SHOULDER, PoseLandmark.LEFT_HIP)
        return if (torso < MIN_TORSO_LENGTH) Pair(false, "Step back from camera.") else Pair(true, "Ready!")
    }
}
