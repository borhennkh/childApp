import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/fitness_native_service.dart';
import '../../domain/models/exercise_definition.dart';

enum FitnessSessionState { idle, active, completed }

class FitnessViewModel extends ChangeNotifier {
  // ── Session state ──────────────────────────────────────────────────────────
  ExerciseDefinition? selectedExercise;
  int repCount = 0;
  FitnessSessionState sessionState = FitnessSessionState.idle;

  int get targetReps => selectedExercise?.targetReps ?? 10;
  bool get isCompleted => repCount >= targetReps;

  // ── Pose quality (Phase A: real MediaPipe detection) ──────────────────────
  double poseQuality = 0.0;

  // ── Native service subscription ───────────────────────────────────────────
  final _nativeService = FitnessNativeService();
  StreamSubscription<Map<String, dynamic>>? _nativeSub;

  // ── Daily rotation logic ───────────────────────────────────────────────────
  ExerciseDefinition get todaysExercise {
    final dayOfYear = _dayOfYear(DateTime.now());
    return kExerciseRotation[dayOfYear % kExerciseRotation.length];
  }

  int _dayOfYear(DateTime date) =>
      date.difference(DateTime(date.year, 1, 1)).inDays;

  // ── Public API ─────────────────────────────────────────────────────────────

  void prepareSession() {
    selectedExercise = todaysExercise;
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  /// Select a specific exercise (used by the exercise picker screen).
  void selectExercise(ExerciseDefinition exercise) {
    selectedExercise = exercise;
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  /// Marks the session as active and resets the rep counter.
  /// Rep counts come exclusively from native events (Phase B).
  void startSession() {
    if (selectedExercise == null) prepareSession();
    repCount = 0;
    sessionState = FitnessSessionState.active;
    notifyListeners();
  }

  void stopSession() {
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  void resetSession() {
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  // ── Native service lifecycle ───────────────────────────────────────────────

  /// Call from ActiveExerciseScreen.initState to start receiving pose events.
  void startNativeListening() {
    _nativeSub?.cancel();
    _nativeSub = _nativeService.eventStream.listen(
      _onNativeEvent,
      onError: (e) => debugPrint('FitnessNativeService error: $e'),
    );
  }

  /// Call from ActiveExerciseScreen.dispose to stop receiving events.
  void stopNativeListening() {
    _nativeSub?.cancel();
    _nativeSub = null;
    poseQuality = 0.0;
    // Do NOT notify here — widget may already be unmounted
  }

  void _onNativeEvent(Map<String, dynamic> event) {
    switch (event['type'] as String?) {
      case 'poseQuality':
        final q = (event['quality'] as num?)?.toDouble() ?? 0.0;
        poseQuality = q.clamp(0.0, 1.0);
        notifyListeners();

      case 'repCount':
        final count = (event['count'] as num?)?.toInt() ?? 0;
        if (sessionState != FitnessSessionState.active) return;
        repCount = count;
        if (repCount >= targetReps) {
          sessionState = FitnessSessionState.completed;
        }
        notifyListeners();
    }
  }

  // ──────────────────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _nativeSub?.cancel();
    super.dispose();
  }
}
