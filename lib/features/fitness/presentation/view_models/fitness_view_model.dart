import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/sport_models.dart';
import '../../data/services/fitness_native_service.dart';
import '../../data/services/sport_api_service.dart';
import '../../domain/models/exercise_definition.dart';

enum FitnessSessionState { idle, active, completed }

class FitnessViewModel extends ChangeNotifier {
  // ── Session state ──────────────────────────────────────────────────────────
  ExerciseDefinition? selectedExercise;
  int repCount = 0;
  FitnessSessionState sessionState = FitnessSessionState.idle;

  // Set when loadDailyExercise is called; used by ExerciseCompleteScreen
  String? childId;

  // Backend-sourced data (nullable until fetched)
  DailyExerciseResponse? dailyResponse;
  SportCompletionResult? lastCompletionResult;

  // Backend-driven rep target overrides hardcoded exercise value
  int? _backendTargetReps;

  int get targetReps => _backendTargetReps ?? selectedExercise?.targetReps ?? 10;
  bool get isCompleted => repCount >= targetReps;

  // ── Pose quality (MediaPipe) ───────────────────────────────────────────────
  double poseQuality = 0.0;

  // ── Services ──────────────────────────────────────────────────────────────
  final _nativeService = FitnessNativeService();
  final _sportApi = SportApiService();
  StreamSubscription<Map<String, dynamic>>? _nativeSub;

  // ── Daily rotation (fallback if backend unavailable) ──────────────────────
  ExerciseDefinition get todaysExercise {
    final dayOfYear = _dayOfYear(DateTime.now());
    return kExerciseRotation[dayOfYear % kExerciseRotation.length];
  }

  int _dayOfYear(DateTime date) =>
      date.difference(DateTime(date.year, 1, 1)).inDays;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Fetch daily exercise from backend and cache result.
  Future<void> loadDailyExercise(String id, {String? sessionId}) async {
    childId = id;
    final response = await _sportApi.getDailyExercise(id, sessionId: sessionId);
    if (response != null) {
      dailyResponse = response;
      _backendTargetReps = response.exercise.targetReps;

      // Find matching local definition for MediaPipe game type
      final match = kExerciseRotation.firstWhere(
        (e) => e.id == response.exercise.id,
        orElse: () => todaysExercise,
      );
      selectedExercise = match;
    } else {
      // Fallback: local rotation
      selectedExercise = todaysExercise;
    }
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  /// Submit completion to backend and store result.
  Future<void> submitCompletion({String? sessionId}) async {
    final id = childId;
    if (id == null) return;
    final exercise = selectedExercise ?? todaysExercise;
    final result = await _sportApi.completeSession(
      childId: id,
      exerciseId: exercise.id,
      actualReps: repCount,
      targetReps: targetReps,
      storySessionId: sessionId,
    );
    lastCompletionResult = result;
    notifyListeners();
  }

  void prepareSession() {
    selectedExercise ??= todaysExercise;
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  void selectExercise(ExerciseDefinition exercise) {
    selectedExercise = exercise;
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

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
    lastCompletionResult = null;
    notifyListeners();
  }

  /// ── Emulator tap-mode ──────────────────────────────────────────────────────
  /// Increments the rep count by 1 without requiring the native camera/MediaPipe
  /// pipeline. Call this when the child taps the screen on an emulator.
  void simulateRep() {
    if (sessionState != FitnessSessionState.active) return;
    repCount++;
    if (repCount >= targetReps) {
      sessionState = FitnessSessionState.completed;
    }
    notifyListeners();
  }

  // ── Native service lifecycle ───────────────────────────────────────────────

  void startNativeListening() {
    _nativeSub?.cancel();
    _nativeSub = _nativeService.eventStream.listen(
      _onNativeEvent,
      onError: (e) => debugPrint('FitnessNativeService error: $e'),
    );
  }

  void stopNativeListening() {
    _nativeSub?.cancel();
    _nativeSub = null;
    poseQuality = 0.0;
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

  @override
  void dispose() {
    _nativeSub?.cancel();
    super.dispose();
  }
}
