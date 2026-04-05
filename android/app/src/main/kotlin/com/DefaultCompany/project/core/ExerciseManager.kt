package com.DefaultCompany.project.core

import android.util.Log
import com.DefaultCompany.project.DebugConfig
import com.DefaultCompany.project.exercises.base.BaseExercise
import com.DefaultCompany.project.models.NormalizedPose

class ExerciseManager : BaseExercise.ExerciseListener {

    companion object { private const val TAG = "ExerciseManager" }

    private var activeExercise: BaseExercise? = null
    private var managerListener: ExerciseManagerListener? = null

    interface ExerciseManagerListener {
        fun onRepCountUpdated(count: Int, exerciseName: String)
        fun onStateChanged(state: BaseExercise.ExerciseState, details: String)
        fun onValidationError(reason: String)
        fun onExerciseComplete(totalReps: Int, duration: Long)
        fun onExerciseChanged(exerciseName: String)
    }

    fun setActiveExercise(exercise: BaseExercise) {
        activeExercise?.reset()
        activeExercise = exercise
        exercise.setListener(this)
        exercise.reset()
        Log.d(TAG, "Active exercise: ${exercise.getName()}")
        managerListener?.onExerciseChanged(exercise.getName())
    }

    fun processPose(pose: NormalizedPose) { activeExercise?.processPose(pose) }

    fun resetCurrentExercise() {
        activeExercise?.reset()
        Log.d(TAG, "Exercise reset")
    }

    fun setListener(listener: ExerciseManagerListener?) { managerListener = listener }

    // ── BaseExercise.ExerciseListener ─────────────────────────────────────────

    override fun onRepCountUpdated(count: Int, exerciseName: String) {
        if (DebugConfig.DEBUG_MODE && DebugConfig.LOG_CALLBACKS) {
            Log.d(DebugConfig.TAG_CALLBACK, "forwarding repCount=$count exercise=$exerciseName")
        }
        managerListener?.onRepCountUpdated(count, exerciseName)
    }

    override fun onStateChanged(state: BaseExercise.ExerciseState, details: String) {
        managerListener?.onStateChanged(state, details)
    }

    override fun onValidationError(reason: String) {
        managerListener?.onValidationError(reason)
    }

    override fun onExerciseComplete(totalReps: Int, duration: Long) {
        managerListener?.onExerciseComplete(totalReps, duration)
    }
}
