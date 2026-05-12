class WheelOption {
  final String id;
  final String name;
  final String emoji;

  const WheelOption({required this.id, required this.name, required this.emoji});

  factory WheelOption.fromJson(Map<String, dynamic> j) => WheelOption(
        id: j['id'] as String,
        name: j['name'] as String,
        emoji: j['emoji'] as String,
      );
}

class DailyExerciseData {
  final String id;
  final String displayName;
  final String emoji;
  final List<String> steps;
  final int targetReps;
  final String gameType;

  const DailyExerciseData({
    required this.id,
    required this.displayName,
    required this.emoji,
    required this.steps,
    required this.targetReps,
    required this.gameType,
  });

  factory DailyExerciseData.fromJson(Map<String, dynamic> j) =>
      DailyExerciseData(
        id: j['id'] as String,
        displayName: j['display_name'] as String,
        emoji: j['emoji'] as String,
        steps: List<String>.from(j['steps'] as List),
        targetReps: j['target_reps'] as int,
        gameType: j['game_type'] as String,
      );
}

class DailyExerciseResponse {
  final DailyExerciseData exercise;
  final List<WheelOption> wheelOptions;
  final int selectedIndex;
  final String? storyHeroName;
  final int fitnessLevel;
  final int currentStreak;
  final bool alreadyCompletedToday;

  const DailyExerciseResponse({
    required this.exercise,
    required this.wheelOptions,
    required this.selectedIndex,
    this.storyHeroName,
    required this.fitnessLevel,
    required this.currentStreak,
    required this.alreadyCompletedToday,
  });

  factory DailyExerciseResponse.fromJson(Map<String, dynamic> j) =>
      DailyExerciseResponse(
        exercise: DailyExerciseData.fromJson(j['exercise'] as Map<String, dynamic>),
        wheelOptions: (j['wheel_options'] as List)
            .map((e) => WheelOption.fromJson(e as Map<String, dynamic>))
            .toList(),
        selectedIndex: j['selected_index'] as int,
        storyHeroName: j['story_hero_name'] as String?,
        fitnessLevel: j['fitness_level'] as int,
        currentStreak: j['current_streak'] as int,
        alreadyCompletedToday: j['already_completed_today'] as bool,
      );
}

class SportCompletionResult {
  final String sessionId;
  final bool levelUp;
  final int oldLevel;
  final int newLevel;
  final int currentStreak;
  final int bestStreak;
  final int totalCompletions;
  final int nextTargetReps;

  const SportCompletionResult({
    required this.sessionId,
    required this.levelUp,
    required this.oldLevel,
    required this.newLevel,
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCompletions,
    required this.nextTargetReps,
  });

  factory SportCompletionResult.fromJson(Map<String, dynamic> j) =>
      SportCompletionResult(
        sessionId: j['session_id'] as String,
        levelUp: j['level_up'] as bool,
        oldLevel: j['old_level'] as int,
        newLevel: j['new_level'] as int,
        currentStreak: j['current_streak'] as int,
        bestStreak: j['best_streak'] as int,
        totalCompletions: j['total_completions'] as int,
        nextTargetReps: j['next_target_reps'] as int,
      );
}

class SportProfileData {
  final int fitnessLevel;
  final int totalCompletions;
  final int currentStreak;
  final int bestStreak;
  final int completionsAtCurrentLevel;
  final int? completionsToNextLevel;

  const SportProfileData({
    required this.fitnessLevel,
    required this.totalCompletions,
    required this.currentStreak,
    required this.bestStreak,
    required this.completionsAtCurrentLevel,
    this.completionsToNextLevel,
  });

  factory SportProfileData.fromJson(Map<String, dynamic> j) => SportProfileData(
        fitnessLevel: j['fitness_level'] as int,
        totalCompletions: j['total_completions'] as int,
        currentStreak: j['current_streak'] as int,
        bestStreak: j['best_streak'] as int,
        completionsAtCurrentLevel: j['completions_at_current_level'] as int,
        completionsToNextLevel: j['completions_to_next_level'] as int?,
      );
}
