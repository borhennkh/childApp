enum ExerciseGameType { frogJump, treasureLift, pushEnemy }

class ExerciseDefinition {
  final String id;
  final String name;
  final int targetReps;
  final String emoji;
  final List<String> steps;
  final ExerciseGameType gameType;

  const ExerciseDefinition({
    required this.id,
    required this.name,
    required this.targetReps,
    required this.emoji,
    required this.steps,
    required this.gameType,
  });
}

// ─── Daily exercise rotation ──────────────────────────────────────────────────
// Index is determined by day-of-year mod 3 so the sequence is predictable.

const List<ExerciseDefinition> kExerciseRotation = [
  ExerciseDefinition(
    id: 'jumping_jack',
    name: 'Jumping Jack',
    targetReps: 10,
    emoji: '⭐',
    gameType: ExerciseGameType.frogJump,
    steps: [
      'Stand with your feet together',
      'Jump out and raise your arms up high',
      'Jump back in and bring your arms down',
      "That's one! You're doing great!",
    ],
  ),
  ExerciseDefinition(
    id: 'squat',
    name: 'Air Squat',
    targetReps: 10,
    emoji: '🦵',
    gameType: ExerciseGameType.treasureLift,
    steps: [
      'Stand with your feet shoulder-width apart',
      'Bend your knees and sit back slowly',
      'Go as low as you can!',
      'Push up to stand. That\'s one rep!',
    ],
  ),
  ExerciseDefinition(
    id: 'sumo_high_pull',
    name: 'Sumo High Pull',
    targetReps: 8,
    emoji: '💪',
    gameType: ExerciseGameType.pushEnemy,
    steps: [
      'Stand wide with feet apart',
      'Squat down low like a superhero',
      'Stand up and pull your arms up high',
      "That's one! You're a champion!",
    ],
  ),
];
