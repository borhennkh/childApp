import 'dart:async';
import 'dart:math' show Random, pi;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart' hide Animation;

import '../../../../core/services/daily_progress_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../view_models/fitness_view_model.dart';
import '../../../bonding/data/activity_reward.dart';
import 'exercise_countdown_screen.dart';

class ExerciseCompleteScreen extends StatefulWidget {
  const ExerciseCompleteScreen({super.key});

  @override
  State<ExerciseCompleteScreen> createState() =>
      _ExerciseCompleteScreenState();
}

class _ExerciseCompleteScreenState extends State<ExerciseCompleteScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _entranceCtrl;

  late Animation<double> _trophyScale;
  late Animation<double> _mascotFade;
  late Animation<double> _headingScale;
  late Animation<double> _subFade;
  late Animation<double> _statsFade;
  late Animation<double> _buttonsFade;

  late final FileLoader _mascotLoader;
  ViewModelInstanceTrigger? _cookieTrigger;
  bool _triggersReady = false;

  // Completion submitted guard
  bool _submitted = false;
  bool _showLevelUp = false;

  @override
  void initState() {
    super.initState();

    _mascotLoader = FileLoader.fromAsset(
      'assets/mascots.riv',
      riveFactory: Factory.rive,
    );

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _trophyScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl,
          curve: const Interval(0.00, 0.40, curve: Curves.elasticOut)));
    _mascotFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl,
          curve: const Interval(0.10, 0.45, curve: Curves.easeOut)));
    _headingScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl,
          curve: const Interval(0.32, 0.65, curve: Curves.elasticOut)));
    _subFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl,
          curve: const Interval(0.50, 0.74, curve: Curves.easeOut)));
    _statsFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl,
          curve: const Interval(0.60, 0.84, curve: Curves.easeOut)));
    _buttonsFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl,
          curve: const Interval(0.78, 1.00, curve: Curves.easeOut)));

    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) _entranceCtrl.forward();
    });

    // Submit completion once, shortly after screen mounts
    Future.delayed(const Duration(milliseconds: 300), _submitCompletion);
  }

  Future<void> _submitCompletion() async {
    if (_submitted) return;
    _submitted = true;

    final vm = context.read<FitnessViewModel>();
    final progress = await DailyProgressService().load();

    await vm.submitCompletion(sessionId: progress.sessionId);

    if (!mounted) return;
    final result = vm.lastCompletionResult;
    if (result != null && result.levelUp) {
      setState(() => _showLevelUp = true);
    }
  }

  void _onMascotLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) return;
    _cookieTrigger = vmi.trigger('anim_cookie');
    vmi.enumerator('FaceEmotion')?.value = 'Happy';
    _triggersReady = true;
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted && _triggersReady) _cookieTrigger?.trigger();
    });
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _mascotLoader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FitnessViewModel>();
    final exercise = vm.selectedExercise ?? vm.todaysExercise;
    final result = vm.lastCompletionResult;
    final daily = vm.dailyResponse;

    return Scaffold(
      body: Stack(
        children: [
          // ── Background ────────────────────────────────────────────────────
          Positioned.fill(child: DecoratedBox(decoration: AppTheme.skyBackground)),

          // ── Confetti ──────────────────────────────────────────────────────
          const Positioned.fill(child: _Confetti()),

          // ── Content ───────────────────────────────────────────────────────
          SafeArea(
            child: LayoutBuilder(
              builder: (_, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: AnimatedBuilder(
                    animation: _entranceCtrl,
                    builder: (_, __) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 1. Trophy
                        ScaleTransition(
                          scale: _trophyScale,
                          child: const Text('🏆', style: TextStyle(fontSize: 80)),
                        ),
                        const SizedBox(height: 6),

                        // 2. Mascot
                        FadeTransition(
                          opacity: _mascotFade,
                          child: SizedBox(
                            width: 120, height: 120,
                            child: RiveWidgetBuilder(
                              fileLoader: _mascotLoader,
                              stateMachineSelector:
                                  const StateMachineNamed('Animations'),
                              dataBind: const AutoBind(),
                              onLoaded: _onMascotLoaded,
                              builder: (context, state) {
                                if (state is RiveLoaded) {
                                  return RiveWidget(
                                      controller: state.controller,
                                      fit: Fit.contain);
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),

                        // 3. Heading
                        ScaleTransition(
                          scale: _headingScale,
                          child: Text('Amazing!',
                              style: GoogleFonts.nunito(
                                  fontSize: 50,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white)),
                        ),
                        const SizedBox(height: 4),

                        // 4. Sub-heading
                        FadeTransition(
                          opacity: _subFade,
                          child: Text(
                            'You finished ${daily?.exercise.displayName ?? exercise.name}!',
                            style: GoogleFonts.nunito(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.white80),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // 5. Stats card (reps + streak + level progress)
                        FadeTransition(
                          opacity: _statsFade,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 16, horizontal: 24),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceGlass,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppTheme.white25),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _StatCell(
                                      label: 'Reps',
                                      value: '${vm.repCount > 0 ? vm.repCount : vm.targetReps}',
                                      emoji: exercise.emoji,
                                    ),
                                    if (result != null) ...[
                                      _StatCell(
                                        label: 'Streak',
                                        value: '${result.currentStreak}',
                                        emoji: result.currentStreak > 0 ? '🔥' : '✨',
                                      ),
                                      _StatCell(
                                        label: 'Level',
                                        value: '${result.newLevel}',
                                        emoji: '⚡',
                                      ),
                                    ],
                                  ],
                                ),
                                // Level progress bar
                                if (result != null) ...[
                                  const SizedBox(height: 14),
                                  _LevelProgressBar(
                                    level: result.newLevel,
                                    completions: result.totalCompletions,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 6. Buttons
                        FadeTransition(
                          opacity: _buttonsFade,
                          child: Column(
                            children: [
                              _GoldButton(
                                label: 'Play Again',
                                onTap: () {
                                  HapticFeedback.mediumImpact();
                                  vm.resetSession();
                                  vm.prepareSession();
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ExerciseCountdownScreen(),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              _OutlineButton(
                                label: 'Done',
                                onTap: () async {
                                  HapticFeedback.lightImpact();
                                  vm.resetSession();
                                  DailyProgressService().markSportDone();
                                  await ActivityReward.grant(context, 'FITNESS');
                                  if (context.mounted) {
                                    Navigator.of(context).popUntil((r) => r.isFirst);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Level-up overlay ───────────────────────────────────────────────
          if (_showLevelUp)
            _LevelUpOverlay(
              newLevel: result?.newLevel ?? 0,
              onDismiss: () => setState(() => _showLevelUp = false),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LEVEL UP OVERLAY
// ─────────────────────────────────────────────────────────────────────────────

class _LevelUpOverlay extends StatefulWidget {
  final int newLevel;
  final VoidCallback onDismiss;
  const _LevelUpOverlay({required this.newLevel, required this.onDismiss});

  @override
  State<_LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<_LevelUpOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _scale = Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();

    // Auto-dismiss after 2.5s
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onDismiss,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => FadeTransition(
          opacity: _fade,
          child: Container(
            color: Colors.black.withValues(alpha: 0.75),
            child: Center(
              child: ScaleTransition(
                scale: _scale,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF352D8A), Color(0xFF6A5EC0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppTheme.ctaGold, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.ctaGold.withValues(alpha: 0.4),
                        blurRadius: 30,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('⭐', style: TextStyle(fontSize: 60)),
                      const SizedBox(height: 12),
                      Text(
                        'LEVEL UP!',
                        style: GoogleFonts.nunito(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.ctaGold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'You reached Level ${widget.newLevel}!',
                        style: GoogleFonts.nunito(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'More reps await! 💪',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.white60,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LEVEL PROGRESS BAR
// ─────────────────────────────────────────────────────────────────────────────

class _LevelProgressBar extends StatelessWidget {
  final int level;
  final int completions;

  const _LevelProgressBar({required this.level, required this.completions});

  // Completions needed per level (mirrors backend FITNESS_LEVELS)
  static const _completionsToNext = [3, 5, 7, 10, 12, 15, 18, 20, 22, null];

  @override
  Widget build(BuildContext context) {
    final idx = (level - 1).clamp(0, _completionsToNext.length - 1);
    final toNext = _completionsToNext[idx];
    if (toNext == null) {
      // Max level
      return Text('MAX LEVEL! 🌟',
          style: GoogleFonts.nunito(
              fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ctaGold));
    }

    // completions is total; approximate within-level completions
    int completionsBeforeLevel = 0;
    for (int i = 0; i < idx; i++) {
      completionsBeforeLevel += _completionsToNext[i] ?? 0;
    }
    final withinLevel = (completions - completionsBeforeLevel).clamp(0, toNext);
    final progress = withinLevel / toNext;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Level $level progress',
                style: GoogleFonts.nunito(
                    fontSize: 12, fontWeight: FontWeight.w600,
                    color: AppTheme.white60)),
            Text('$withinLevel / $toNext',
                style: GoogleFonts.nunito(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: AppTheme.ctaGold)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppTheme.white08,
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppTheme.ctaGold),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONFETTI
// ─────────────────────────────────────────────────────────────────────────────

class _ConfettiParticle {
  double x, y;
  final double vx, vy;
  final double rotation;
  final double rotationSpeed;
  final double size;
  final Color color;

  _ConfettiParticle({
    required this.x, required this.y,
    required this.vx, required this.vy,
    required this.rotation, required this.rotationSpeed,
    required this.size, required this.color,
  });

  void update(double dt) {
    x += vx * dt;
    y += vy * dt;
  }
}

class _Confetti extends StatefulWidget {
  const _Confetti();
  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> {
  static const _particleCount = 60;
  static const _colors = [
    AppTheme.ctaGold, AppTheme.ctaAmber, AppTheme.gradientStart,
    AppTheme.gradientEnd, AppTheme.successLight,
    Color(0xFFFF6B6B), Color(0xFF4ECDC4), Colors.white,
  ];

  final _rng = Random();
  final List<_ConfettiParticle> _particles = [];
  Timer? _timer;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _spawnParticles();
      _timer = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (!mounted) return;
        setState(() {
          for (final p in _particles) p.update(30);
          _particles.removeWhere((p) => p.y > _size.height + 40);
        });
      });
    });
  }

  void _spawnParticles() {
    if (_size == Size.zero) return;
    _particles.clear();
    for (int i = 0; i < _particleCount; i++) {
      _particles.add(_ConfettiParticle(
        x: _rng.nextDouble() * _size.width,
        y: -20 - _rng.nextDouble() * 200,
        vx: (_rng.nextDouble() - 0.5) * 0.08,
        vy: 0.06 + _rng.nextDouble() * 0.10,
        rotation: _rng.nextDouble() * pi * 2,
        rotationSpeed: (_rng.nextDouble() - 0.5) * 0.05,
        size: 6 + _rng.nextDouble() * 8,
        color: _colors[_rng.nextInt(_colors.length)],
      ));
    }
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, constraints) {
      _size = constraints.biggest;
      return CustomPaint(painter: _ConfettiPainter(_particles));
    });
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  _ConfettiPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final paint = Paint()..color = p.color;
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset.zero, width: p.size, height: p.size * 0.55),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => true;
}

// ─────────────────────────────────────────────────────────────────────────────
// STAT CELL
// ─────────────────────────────────────────────────────────────────────────────

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;
  const _StatCell({required this.label, required this.value, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.nunito(
            fontSize: 36, fontWeight: FontWeight.w900, color: AppTheme.ctaGold)),
        Text(label, style: GoogleFonts.nunito(
            fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.white60)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BUTTONS
// ─────────────────────────────────────────────────────────────────────────────

class _GoldButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _GoldButton({required this.label, required this.onTap});
  @override State<_GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<_GoldButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity, height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: AppTheme.ctaGradientColors,
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(
                color: AppTheme.ctaAmber.withValues(alpha: 0.4),
                blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Text(widget.label,
              style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w800,
                  color: const Color(0xFF3D1A00))),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.onTap});
  @override State<_OutlineButton> createState() => _OutlineButtonState();
}

class _OutlineButtonState extends State<_OutlineButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity, height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.surfaceGlass,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.white25),
          ),
          child: Text(widget.label,
              style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.w700,
                  color: AppTheme.white80)),
        ),
      ),
    );
  }
}
