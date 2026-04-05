import 'dart:async';
import 'dart:math' show Random, pi;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart' hide Animation;

import '../../../../core/theme/app_theme.dart';
import '../view_models/fitness_view_model.dart';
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

  // Sequential staging — each element gets its own interval
  late Animation<double> _trophyScale;   // 0.00 – 0.40  elasticOut
  late Animation<double> _mascotFade;    // 0.10 – 0.45  easeOut  (cookie mascot)
  late Animation<double> _headingScale;  // 0.32 – 0.65  elasticOut
  late Animation<double> _subFade;       // 0.50 – 0.74  easeOut
  late Animation<double> _statsFade;     // 0.60 – 0.84  easeOut
  late Animation<double> _buttonsFade;   // 0.78 – 1.00  easeOut  ← buttons last

  // ── Rive mascot (cookie animation) ─────────────────────────────────────────
  late final FileLoader _mascotLoader;
  ViewModelInstanceTrigger? _cookieTrigger;
  bool _triggersReady = false;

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
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.00, 0.40, curve: Curves.elasticOut),
      ),
    );

    _mascotFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.10, 0.45, curve: Curves.easeOut),
      ),
    );

    _headingScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.32, 0.65, curve: Curves.elasticOut),
      ),
    );

    _subFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.50, 0.74, curve: Curves.easeOut),
      ),
    );

    _statsFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.60, 0.84, curve: Curves.easeOut),
      ),
    );

    _buttonsFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.78, 1.00, curve: Curves.easeOut),
      ),
    );

    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) _entranceCtrl.forward();
    });
  }

  // ── Rive callbacks ──────────────────────────────────────────────────────────

  void _onMascotLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) return;

    _cookieTrigger = vmi.trigger('anim_cookie');
    vmi.enumerator('FaceEmotion')?.value = 'Happy';
    _triggersReady = true;

    // Fire cookie immediately — the screen entrance animation provides pacing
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
    final vm = context.read<FitnessViewModel>();
    final exercise = vm.selectedExercise ?? vm.todaysExercise;

    return Scaffold(
      body: Stack(
        children: [
          // ── Background ──────────────────────────────────────────────────
          Positioned.fill(
            child: DecoratedBox(decoration: AppTheme.skyBackground),
          ),

          // ── Confetti ────────────────────────────────────────────────────
          const Positioned.fill(child: _Confetti()),

          // ── Content ─────────────────────────────────────────────────────
          SafeArea(
            child: LayoutBuilder(
              builder: (_, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight),
                  child: AnimatedBuilder(
                    animation: _entranceCtrl,
                    builder: (_, __) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 1. Trophy  ─ first on stage
                        ScaleTransition(
                          scale: _trophyScale,
                          child: const Text('🏆',
                              style: TextStyle(fontSize: 80)),
                        ),
                        const SizedBox(height: 6),

                        // 2. Mascot eating cookie  ─ fades in right after trophy
                        FadeTransition(
                          opacity: _mascotFade,
                          child: SizedBox(
                            width: 120,
                            height: 120,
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
                                    fit: Fit.contain,
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),

                        // 3. "Amazing!"  ─ pops in shortly after trophy
                        ScaleTransition(
                          scale: _headingScale,
                          child: Text(
                            'Amazing!',
                            style: GoogleFonts.nunito(
                              fontSize: 50,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),

                        // 4. Sub-heading  ─ fades in after heading settles
                        FadeTransition(
                          opacity: _subFade,
                          child: Text(
                            'You finished ${exercise.name}!',
                            style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.white80,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // 5. Stats card  ─ appears after sub-heading
                        FadeTransition(
                          opacity: _statsFade,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 16, horizontal: 32),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceGlass,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                  color: AppTheme.white25, width: 1),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _StatCell(
                                  label: 'Reps',
                                  value: '${exercise.targetReps}',
                                  emoji: exercise.emoji,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 6. Buttons  ─ last, so celebration has a moment first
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
                            onTap: () {
                              HapticFeedback.lightImpact();
                              vm.resetSession();
                              Navigator.of(context)
                                  .popUntil((r) => r.isFirst);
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
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONFETTI (no external packages — CustomPainter + Timer)
// ─────────────────────────────────────────────────────────────────────────────

class _ConfettiParticle {
  double x, y;
  final double vx, vy;
  final double rotation;
  final double rotationSpeed;
  final double size;
  final Color color;

  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rotation,
    required this.rotationSpeed,
    required this.size,
    required this.color,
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
    AppTheme.ctaGold,
    AppTheme.ctaAmber,
    AppTheme.gradientStart,
    AppTheme.gradientEnd,
    AppTheme.successLight,
    Color(0xFFFF6B6B),
    Color(0xFF4ECDC4),
    Colors.white,
  ];

  final _rng = Random();
  final List<_ConfettiParticle> _particles = [];
  Timer? _timer;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    // Spawn particles once we have size (first tick after layout)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _spawnParticles();
      _timer = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (!mounted) return;
        setState(() {
          for (final p in _particles) {
            p.update(30);
          }
          // Remove particles that have fallen off-screen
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
        y: -20 - _rng.nextDouble() * 200, // start above screen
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
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, constraints) {
      _size = constraints.biggest;
      return CustomPaint(
        painter: _ConfettiPainter(_particles),
      );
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

  const _StatCell(
      {required this.label, required this.value, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 32)),
        const SizedBox(height: 4),
        Text(value,
            style: GoogleFonts.nunito(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: AppTheme.ctaGold)),
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.white60)),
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

  @override
  State<_GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<_GoldButton> {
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
          child: Text(widget.label,
              style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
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

  @override
  State<_OutlineButton> createState() => _OutlineButtonState();
}

class _OutlineButtonState extends State<_OutlineButton> {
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
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.surfaceGlass,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.white25, width: 1),
          ),
          child: Text(widget.label,
              style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.white80)),
        ),
      ),
    );
  }
}
