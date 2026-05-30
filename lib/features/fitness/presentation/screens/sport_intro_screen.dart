import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/daily_progress_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../view_models/fitness_view_model.dart';
import 'exercise_wheel_screen.dart';

class SportIntroScreen extends StatefulWidget {
  final String childId;
  const SportIntroScreen({super.key, required this.childId});

  @override
  State<SportIntroScreen> createState() => _SportIntroScreenState();
}

class _SportIntroScreenState extends State<SportIntroScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _heroFade;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;
  late Animation<double> _btnFade;

  bool _loading = true;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));

    _heroFade  = CurvedAnimation(parent: _ctrl,
        curve: const Interval(0.00, 0.50, curve: Curves.easeOut));
    _cardFade  = CurvedAnimation(parent: _ctrl,
        curve: const Interval(0.25, 0.70, curve: Curves.easeOut));
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl,
        curve: const Interval(0.25, 0.70, curve: Curves.easeOutCubic)));
    _btnFade   = CurvedAnimation(parent: _ctrl,
        curve: const Interval(0.60, 1.00, curve: Curves.easeOut));

    _loadData();
  }

  Future<void> _loadData() async {
    final vm = context.read<FitnessViewModel>();
    final progress = await DailyProgressService().load();
    await vm.loadDailyExercise(widget.childId, sessionId: progress.sessionId);
    if (mounted) {
      setState(() => _loading = false);
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FitnessViewModel>();
    final daily = vm.dailyResponse;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: DecoratedBox(decoration: AppTheme.skyBackground)),
          SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.ctaGold))
                : _buildContent(context, vm, daily),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, FitnessViewModel vm, dynamic daily) {
    final streak = daily?.currentStreak ?? 0;
    final level  = daily?.fitnessLevel ?? 1;
    final heroName = daily?.storyHeroName;
    final exercise = daily?.exercise;
    final targetReps = vm.targetReps;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Column(
        children: [
          // ── Back ────────────────────────────────────────────────────────────
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white70, size: 22),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),

          const Spacer(),

          // ── Hero emoji + headline ────────────────────────────────────────────
          FadeTransition(
            opacity: _heroFade,
            child: Column(
              children: [
                const Text('⚽', style: TextStyle(fontSize: 72)),
                const SizedBox(height: 12),
                Text(
                  heroName != null
                      ? "$heroName trained hard.\nNow it's your turn!"
                      : 'Time to Train!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── Info card ────────────────────────────────────────────────────────
          FadeTransition(
            opacity: _cardFade,
            child: SlideTransition(
              position: _cardSlide,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.glassCard(radius: 20),
                  child: Column(
                    children: [
                      if (exercise != null)
                        _InfoRow(
                          emoji: exercise.emoji,
                          label: "Today's exercise",
                          value: '${exercise.displayName}  ×$targetReps reps',
                        ),
                      if (exercise != null) const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _BadgeChip(
                              emoji: '⚡',
                              label: 'Level $level',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _BadgeChip(
                              emoji: streak > 0 ? '🔥' : '✨',
                              label: streak > 0 ? '$streak day streak' : 'Start streak!',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const Spacer(),

          // ── CTA button ──────────────────────────────────────────────────────
          FadeTransition(
            opacity: _btnFade,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
              child: _SpinButton(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ExerciseWheelScreen(),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  const _InfoRow({required this.emoji, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.nunito(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: AppTheme.white60)),
              Text(value,
                  style: GoogleFonts.nunito(
                      fontSize: 16, fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ],
          ),
        ),
      ],
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String emoji;
  final String label;
  const _BadgeChip({required this.emoji, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: AppTheme.white08,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.white25),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                    fontSize: 14, fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _SpinButton extends StatefulWidget {
  final VoidCallback onTap;
  const _SpinButton({required this.onTap});

  @override
  State<_SpinButton> createState() => _SpinButtonState();
}

class _SpinButtonState extends State<_SpinButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: AppTheme.ctaGradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.ctaAmber.withValues(alpha: 0.45),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🎡', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Text(
                'Spin the Wheel!',
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF3D1A00),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
