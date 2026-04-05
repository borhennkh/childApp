import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/exercise_definition.dart';
import '../view_models/fitness_view_model.dart';
import 'exercise_tutorial_screen.dart';

class ExercisePickerScreen extends StatelessWidget {
  const ExercisePickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.skyBackground,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Back ────────────────────────────────────────────────────────
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white70, size: 22),
                onPressed: () => Navigator.of(context).pop(),
              ),

              // ── Title ────────────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 4),
                child: Text(
                  'Choose your activity',
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                child: Text(
                  'Pick one to get started!',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white60,
                  ),
                ),
              ),

              // ── Cards ────────────────────────────────────────────────────────
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  itemCount: kExerciseRotation.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, i) {
                    final exercise = kExerciseRotation[i];
                    return _ExerciseCard(exercise: exercise);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _ExerciseCard extends StatefulWidget {
  final ExerciseDefinition exercise;
  const _ExerciseCard({required this.exercise});

  @override
  State<_ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<_ExerciseCard> {
  bool _pressed = false;

  void _onTap(BuildContext context) {
    HapticFeedback.mediumImpact();
    context.read<FitnessViewModel>().selectExercise(widget.exercise);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ExerciseTutorialScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        _onTap(context);
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surfaceGlass,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.white25, width: 1),
          ),
          child: Row(
            children: [
              // Emoji
              Text(e.emoji, style: const TextStyle(fontSize: 44)),
              const SizedBox(width: 20),

              // Name + reps
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.name,
                      style: GoogleFonts.nunito(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${e.targetReps} reps',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ctaGold,
                      ),
                    ),
                  ],
                ),
              ),

              // Arrow
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white38, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
