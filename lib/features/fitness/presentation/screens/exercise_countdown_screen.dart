import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart' hide Animation;

import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../view_models/fitness_view_model.dart';
import 'active_exercise_screen.dart';

class ExerciseCountdownScreen extends StatefulWidget {
  const ExerciseCountdownScreen({super.key});

  @override
  State<ExerciseCountdownScreen> createState() =>
      _ExerciseCountdownScreenState();
}

class _ExerciseCountdownScreenState extends State<ExerciseCountdownScreen>
    with SingleTickerProviderStateMixin {
  // ── Countdown state ────────────────────────────────────────────────────────
  int _count = 3;
  Timer? _timer;

  late final AnimationController _pulseCtrl;
  late final Animation<double> _scaleAnim;

  // ── Rive mascot ────────────────────────────────────────────────────────────
  late final FileLoader _fileLoader;

  ViewModelInstanceTrigger? _waveTrigger;
  ViewModelInstanceTrigger? _happyTrigger;
  ViewModelInstanceTrigger? _idleTrigger;

  bool _triggersReady = false;

  // ────────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();

    // Countdown scale animation
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scaleAnim = Tween<double>(begin: 1.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut),
    );

    // Rive file loader — same asset as home screen
    _fileLoader = FileLoader.fromAsset(
      'assets/mascots.riv',
      riveFactory: Factory.rive,
    );

    _startCountdown();
  }

  // ── Rive callbacks ─────────────────────────────────────────────────────────

  void _onRiveLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) return;

    _waveTrigger  = vmi.trigger('anim_wave');
    _happyTrigger = vmi.trigger('anim_happy');
    _idleTrigger  = vmi.trigger('anim_idle');

    // Keep the happy face expression active
    vmi.enumerator('FaceEmotion')?.value = 'Happy';

    _triggersReady = true;

    // Sequence: wave immediately → happy at ~1 s → idle at ~3 s
    Future.delayed(const Duration(milliseconds: 120), () {
      if (!mounted || !_triggersReady) return;
      _waveTrigger?.trigger();
    });

    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted || !_triggersReady) return;
      _happyTrigger?.trigger();
    });

    Future.delayed(const Duration(milliseconds: 3000), () {
      if (!mounted || !_triggersReady) return;
      _idleTrigger?.trigger();
    });
  }

  void _fireTrigger(ViewModelInstanceTrigger? trigger) {
    if (_triggersReady) trigger?.trigger();
  }

  // ── Countdown logic ────────────────────────────────────────────────────────

  void _startCountdown() {
    // Play the full countdown audio once — 3 → 2 → 1 → GO are all in this file.
    // The 1-second Timer below stays in sync naturally.
    SoundService.instance.play('tick.mp3');

    _pulseCtrl.forward(from: 0);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _count--);
      _pulseCtrl.forward(from: 0);

      if (_count > 0) {
        // Subtle happy reaction on each tick
        _fireTrigger(_happyTrigger);
      } else {
        // "GO!" — let the audio tail finish before navigating
        _fireTrigger(_happyTrigger);
        t.cancel();
        Timer(const Duration(milliseconds: 800), _navigateToExercise);
      }
    });
  }

  void _navigateToExercise() {
    if (!mounted) return;
    context.read<FitnessViewModel>().startMockSession();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ActiveExerciseScreen()),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    _fileLoader.dispose();
    SoundService.instance.stopMain();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FitnessViewModel>();
    final exercise = vm.selectedExercise ?? vm.todaysExercise;
    final size = MediaQuery.of(context).size;

    // Mascot size: responsive, capped so it doesn't crowd the countdown number
    final mascotSize = (size.width * 0.40).clamp(120.0, 180.0);

    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.skyBackground,
        child: SizedBox.expand(
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Exercise reminder ──────────────────────────────────────
                Text(
                  exercise.emoji,
                  style: const TextStyle(fontSize: 48),
                ),
                const SizedBox(height: 8),
                Text(
                  exercise.name,
                  style: GoogleFonts.nunito(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.white80,
                  ),
                ),
                const SizedBox(height: 40),

                // ── Countdown number (primary) ─────────────────────────────
                ScaleTransition(
                  scale: _scaleAnim,
                  child: _count > 0
                      ? Text(
                          '$_count',
                          style: GoogleFonts.nunito(
                            fontSize: 120,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1,
                          ),
                        )
                      : Text(
                          'GO!',
                          style: GoogleFonts.nunito(
                            fontSize: 80,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.ctaGold,
                            height: 1,
                          ),
                        ),
                ),
                const SizedBox(height: 20),

                // ── Mascot (secondary) ─────────────────────────────────────
                SizedBox(
                  width: mascotSize,
                  height: mascotSize,
                  child: RiveWidgetBuilder(
                    fileLoader: _fileLoader,
                    stateMachineSelector:
                        const StateMachineNamed('Animations'),
                    dataBind: const AutoBind(),
                    onLoaded: _onRiveLoaded,
                    builder: (context, state) {
                      if (state is RiveLoaded) {
                        return RiveWidget(
                          controller: state.controller,
                          fit: Fit.contain,
                        );
                      }
                      // Invisible placeholder while loading
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // ── Hint ──────────────────────────────────────────────────
                Text(
                  'Get ready!',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white60,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
