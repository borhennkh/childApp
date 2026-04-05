import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../view_models/fitness_view_model.dart';
import 'exercise_countdown_screen.dart';

class ExerciseTutorialScreen extends StatelessWidget {
  const ExerciseTutorialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FitnessViewModel>();
    final exercise = vm.selectedExercise ?? vm.todaysExercise;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.skyBackground,
        child: SafeArea(
          child: Column(
            children: [
              // ── Back button ────────────────────────────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white70, size: 22),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // ── Exercise emoji ─────────────────────────────────────
                      Text(
                        exercise.emoji,
                        style: TextStyle(fontSize: size.width * 0.22),
                      ),
                      const SizedBox(height: 20),

                      // ── Exercise name ──────────────────────────────────────
                      Text(
                        exercise.name,
                        style: GoogleFonts.nunito(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),

                      // ── Reps label ─────────────────────────────────────────
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceGlass,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.white25, width: 1),
                        ),
                        child: Text(
                          '${exercise.targetReps} reps',
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ctaGold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),

                      // ── Instruction steps ──────────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceGlass,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.white25, width: 1),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int i = 0;
                                i < exercise.steps.length;
                                i++) ...[
                              _StepRow(
                                  number: i + 1, text: exercise.steps[i]),
                              if (i < exercise.steps.length - 1)
                                const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── CTA ────────────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                child: _CtaButton(
                  label: "Let's Go! 🚀",
                  onTap: () async {
                    HapticFeedback.mediumImpact();
                    // Wait for whoosh to finish before opening countdown,
                    // so tick.mp3 doesn't start while whoosh is still playing.
                    await SoundService.instance.playSfxAwait('whoosh.mp3');
                    if (context.mounted) {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const ExerciseCountdownScreen(),
                      ));
                    }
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

// ─── Step row ──────────────────────────────────────────────────────────────────
class _StepRow extends StatelessWidget {
  final int number;
  final String text;

  const _StepRow({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.gradientStart.withValues(alpha: 0.7),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.white80,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Gold CTA button ───────────────────────────────────────────────────────────
class _CtaButton extends StatefulWidget {
  final String label;
  final Future<void> Function() onTap;

  const _CtaButton({required this.label, required this.onTap});

  @override
  State<_CtaButton> createState() => _CtaButtonState();
}

class _CtaButtonState extends State<_CtaButton> {
  bool _pressed = false;
  bool _busy    = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _busy ? null : (_) => setState(() => _pressed = true),
      onTapUp: _busy ? null : (_) async {
        setState(() { _pressed = false; _busy = true; });
        await widget.onTap();
        if (mounted) setState(() => _busy = false);
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: AppTheme.ctaGradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.ctaAmber.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            widget.label,
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF3D1A00),
            ),
          ),
        ),
      ),
    );
  }
}
