package com.DefaultCompany.project.exercises.base

import com.DefaultCompany.project.DebugConfig
import com.DefaultCompany.project.models.NormalizedPose

abstract class BaseExercise {

    enum class ExerciseState { IDLE, READY, IN_PROGRESS, COMPLETED }

    interface ExerciseListener {
        fun onRepCountUpdated(count: Int, exerciseName: String)
        fun onStateChanged(state: ExerciseState, details: String = "")
        fun onValidationError(reason: String)
        fun onExerciseComplete(totalReps: Int, duration: Long)
    }

    abstract fun processPose(pose: NormalizedPose)
    abstract fun reset()
    abstract fun getName(): String
    abstract fun getDescription(): String
    abstract fun isPoseValid(pose: NormalizedPose): Pair<Boolean, String>

    private var _repCount: Int = 0
    private var _currentState: ExerciseState = ExerciseState.IDLE

    var repCount: Int
        get() = _repCount
        protected set(value) { _repCount = value }

    var currentState: ExerciseState
        get() = _currentState
        protected set(value) { _currentState = value }

    private var listener: ExerciseListener? = null
    protected var startTime: Long = 0L

    fun setListener(listener: ExerciseListener?) { this.listener = listener }

    protected fun notifyRepCountUpdated() {
        if (DebugConfig.DEBUG_MODE && DebugConfig.LOG_CALLBACKS) {
            android.util.Log.d(DebugConfig.TAG_CALLBACK,
                "notifyRepCountUpdated count=$repCount exercise=${getName()}")
        }
        listener?.onRepCountUpdated(repCount, getName())
    }

    protected fun notifyStateChanged(details: String = "") {
        listener?.onStateChanged(currentState, details)
    }

    protected fun notifyValidationError(reason: String) {
        listener?.onValidationError(reason)
    }

    protected fun notifyExerciseComplete() {
        val duration = (System.currentTimeMillis() - startTime) / 1000
        listener?.onExerciseComplete(repCount, duration)
    }
}
