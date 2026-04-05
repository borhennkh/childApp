import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/exercise_definition.dart';

enum FitnessSessionState { idle, active, completed }

class FitnessViewModel extends ChangeNotifier {
  // ── Session state ──────────────────────────────────────────────────────────
  ExerciseDefinition? selectedExercise;
  int repCount = 0;
  FitnessSessionState sessionState = FitnessSessionState.idle;

  int get targetReps => selectedExercise?.targetReps ?? 10;
  bool get isCompleted => repCount >= targetReps;

  // ── Mock timer ─────────────────────────────────────────────────────────────
  Timer? _mockTimer;

  // ── Daily rotation logic ───────────────────────────────────────────────────
  /// Returns today's exercise based on day-of-year mod 3.
  /// Deterministic — same result all day, rotates daily.
  ExerciseDefinition get todaysExercise {
    final dayOfYear = _dayOfYear(DateTime.now());
    return kExerciseRotation[dayOfYear % kExerciseRotation.length];
  }

  int _dayOfYear(DateTime date) {
    return date.difference(DateTime(date.year, 1, 1)).inDays;
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Assigns today's exercise and resets state. Call before navigating to tutorial.
  void prepareSession() {
    selectedExercise = todaysExercise;
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  /// Starts the mock rep simulation (one rep every 2 seconds).
  void startMockSession() {
    if (selectedExercise == null) prepareSession();
    sessionState = FitnessSessionState.active;
    repCount = 0;
    notifyListeners();

    _mockTimer?.cancel();
    _mockTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (repCount < targetReps) {
        repCount++;
        if (repCount >= targetReps) {
          sessionState = FitnessSessionState.completed;
          _mockTimer?.cancel();
        }
        notifyListeners();
      }
    });
  }

  /// Stops the session without completing it.
  void stopSession() {
    _mockTimer?.cancel();
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  /// Called by ActiveExerciseScreen when user taps "Play Again".
  void resetSession() {
    _mockTimer?.cancel();
    repCount = 0;
    sessionState = FitnessSessionState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _mockTimer?.cancel();
    super.dispose();
  }
}
