import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart' hide Animation, PaintingStyle;

import '../../../../core/theme/app_theme.dart';
import '../view_models/fitness_view_model.dart';
import '../widgets/exercise_game_view.dart';
import 'exercise_complete_screen.dart';

// ── Mascot logical states ───────────────────────────────────────────────────
enum _MascotState { idle, encouraging, celebrating, nearCompletion }

const _kFeedbackMessages = [
  'Great job! 🌟',
  'Keep going! 💪',
  'Nice move! ⭐',
  'You got this! 🔥',
];

class ActiveExerciseScreen extends StatefulWidget {
  const ActiveExerciseScreen({super.key});

  @override
  State<ActiveExerciseScreen> createState() => _ActiveExerciseScreenState();
}

class _ActiveExerciseScreenState extends State<ActiveExerciseScreen> {
  // ── Navigation ─────────────────────────────────────────────────────────────
  bool _navigated = false;

  // ── Game intensity ─────────────────────────────────────────────────────────
  bool _isGameIntense = false;
  bool _alreadyShownAlmost = false;

  // ── Feedback cycling ──────────────────────────────────────────────────────
  int _feedbackIndex = 0;
  Timer? _feedbackTimer;

  // ── Mascot speech bubble ──────────────────────────────────────────────────
  String? _mascotSpeech;
  Timer? _mascotSpeechTimer;

  // ── Floating +1 ───────────────────────────────────────────────────────────
  int _floatingPlusGen = 0;
  int _prevRepCount = 0;

  // ── Rive mascot ────────────────────────────────────────────────────────────
  late final FileLoader _mascotLoader;
  ViewModelInstanceTrigger? _waveTrigger;
  ViewModelInstanceTrigger? _happyTrigger;
  ViewModelInstanceTrigger? _idleTrigger;
  bool _triggersReady = false;

  _MascotState _mascotState = _MascotState.idle;
  DateTime? _lastTriggerTime;        // cooldown guard (~1.5 s between triggers)
  Timer? _mascotReturnIdleTimer;     // return-to-idle after celebrate/encourage

  int _mascotRepCount = 0;
  bool _mascotNearEndFired = false;  // guard for ≥80 % celebration
  Timer? _idleWatchTimer;            // detects no-rep stretches (~4 s)

  // ── ViewModel ─────────────────────────────────────────────────────────────
  late FitnessViewModel _vm;

  // ── Camera ─────────────────────────────────────────────────────────────────
  CameraController? _cameraController;
  bool _cameraReady = false;

  // ───────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _vm = context.read<FitnessViewModel>();
    _vm.addListener(_onVmChanged);

    _mascotLoader = FileLoader.fromAsset(
      'assets/mascots.riv',
      riveFactory: Factory.rive,
    );

    _initCamera();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // "GO!" speech bubble for 1.5 s
      _setMascotSpeech('GO! 🚀', duration: const Duration(milliseconds: 1500));
      // Feedback cycling: first message at 3 s, then every 4 s
      _feedbackTimer = Timer(const Duration(seconds: 3), _cycleFeedback);
      // Start idle watch — fires if no rep arrives in 4.5 s
      _resetIdleTimer();
    });
  }

  // ── Camera ─────────────────────────────────────────────────────────────────

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();

      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _cameraReady = true;
      });
    } catch (e) {
      // Camera unavailable (emulator, permissions denied, etc.) — keep black bg
      debugPrint('ActiveExerciseScreen camera init failed: $e');
    }
  }

  /// Full-screen cover-fill camera preview.
  Widget _buildCameraPreview() {
    final controller = _cameraController!;
    // previewSize reflects sensor orientation (landscape).
    // Swap width/height so FittedBox scales correctly in portrait.
    final preview = controller.value.previewSize ?? const Size(1, 1);
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: preview.height,
          height: preview.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  // ── Rive callbacks ─────────────────────────────────────────────────────────

  void _onMascotRiveLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) return;

    _waveTrigger  = vmi.trigger('anim_wave');
    _happyTrigger = vmi.trigger('anim_happy');
    _idleTrigger  = vmi.trigger('anim_idle');

    vmi.enumerator('FaceEmotion')?.value = 'Happy';

    _triggersReady = true;

    // Enter idle baseline once loaded
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _toIdle();
    });
  }

  void _fireMascot(ViewModelInstanceTrigger? trigger) {
    if (_triggersReady) trigger?.trigger();
  }

  // Returns true if 1.5 s has elapsed since the last trigger (spam guard).
  bool _canTrigger() {
    if (_lastTriggerTime == null) return true;
    return DateTime.now().difference(_lastTriggerTime!) >=
        const Duration(milliseconds: 1500);
  }

  void _recordTrigger() => _lastTriggerTime = DateTime.now();

  // ── State transitions ─────────────────────────────────────────────────────

  void _toIdle() {
    _mascotState = _MascotState.idle;
    _fireMascot(_idleTrigger);
    _recordTrigger();
  }

  /// Gentle wave — used when no rep has arrived for ~4 s.
  void _toEncouraging() {
    if (!_canTrigger() || _mascotState == _MascotState.encouraging) return;
    _mascotReturnIdleTimer?.cancel();
    _mascotState = _MascotState.encouraging;
    _fireMascot(_waveTrigger);
    _recordTrigger();
    _mascotReturnIdleTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) _toIdle();
    });
  }

  /// Happy burst every 2–3 reps (cooldown prevents spam).
  void _toCelebrating() {
    if (!_canTrigger() || _mascotState == _MascotState.celebrating) return;
    _mascotReturnIdleTimer?.cancel();
    _mascotState = _MascotState.celebrating;
    _fireMascot(_happyTrigger);
    _recordTrigger();
    _mascotReturnIdleTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) _toIdle();
    });
  }

  /// Strong happy at ≥80 % — fires once, bypasses cooldown.
  void _toNearCompletion() {
    _mascotReturnIdleTimer?.cancel();
    _mascotState = _MascotState.nearCompletion;
    _fireMascot(_happyTrigger);
    _recordTrigger();
    _mascotReturnIdleTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) _toIdle();
    });
  }

  /// Resets the no-rep idle watch (4 s).
  void _resetIdleTimer() {
    _idleWatchTimer?.cancel();
    _idleWatchTimer = Timer(const Duration(milliseconds: 4000), () {
      if (!mounted) return;
      _toEncouraging();
    });
  }

  /// Shows a message in the mascot speech bubble and auto-clears after [duration].
  void _setMascotSpeech(String msg,
      {Duration duration = const Duration(seconds: 2)}) {
    _mascotSpeechTimer?.cancel();
    setState(() => _mascotSpeech = msg);
    _mascotSpeechTimer = Timer(duration, () {
      if (mounted) setState(() => _mascotSpeech = null);
    });
  }

  /// Completion sequence: happy reaction → navigate to complete screen.
  /// Cookie animation plays on ExerciseCompleteScreen where it has full time.
  void _triggerCompletionSequence() {
    _mascotReturnIdleTimer?.cancel();
    _idleWatchTimer?.cancel();

    _fireMascot(_happyTrigger);

    Timer(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ExerciseCompleteScreen()),
      );
    });
  }

  // ── ViewModel listener ─────────────────────────────────────────────────────

  void _onVmChanged() {
    if (!mounted) return;
    final vm = _vm;

    // ── Rep count changed ──────────────────────────────────────────────────
    if (vm.repCount != _prevRepCount) {
      _prevRepCount = vm.repCount;
      setState(() => _floatingPlusGen++);

      // Reset idle watch whenever a rep lands
      _resetIdleTimer();

      // Mascot: celebrate every 3rd rep (cooldown prevents spam)
      _mascotRepCount++;
      if (_mascotRepCount % 3 == 0) {
        _toCelebrating();
      }

      // Mascot: strong encouragement at ≥80 % (fires once only)
      final threshold80 = (vm.targetReps * 0.8).ceil();
      if (!_mascotNearEndFired &&
          vm.repCount >= threshold80 &&
          vm.repCount < vm.targetReps) {
        _mascotNearEndFired = true;
        _toNearCompletion();
      }

      // UI + game intensity at ≥ 90 %
      final threshold90 = (vm.targetReps * 0.9).ceil();
      if (!_alreadyShownAlmost &&
          vm.repCount >= threshold90 &&
          vm.repCount < vm.targetReps) {
        _alreadyShownAlmost = true;
        setState(() => _isGameIntense = true);
        _setMascotSpeech('Almost there! 🔥',
            duration: const Duration(milliseconds: 2200));
      }
    }

    // ── Session completed ──────────────────────────────────────────────────
    if (vm.sessionState == FitnessSessionState.completed && !_navigated) {
      _navigated = true;
      _feedbackTimer?.cancel();
      _mascotSpeechTimer?.cancel();
      _triggerCompletionSequence(); // cancels idle timers, runs happy→cookie→flash
    }
  }

  // ── Screen logic ───────────────────────────────────────────────────────────

  void _cycleFeedback() {
    if (!mounted) return;
    final msg = _kFeedbackMessages[_feedbackIndex % _kFeedbackMessages.length];
    _feedbackIndex++;
    _setMascotSpeech(msg);
    _feedbackTimer = Timer(const Duration(seconds: 4), _cycleFeedback);
  }

  @override
  void dispose() {
    _vm.removeListener(_onVmChanged);
    _feedbackTimer?.cancel();
    _mascotSpeechTimer?.cancel();
    _idleWatchTimer?.cancel();
    _mascotReturnIdleTimer?.cancel();
    _mascotLoader.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  // ───────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final vm    = context.watch<FitnessViewModel>();
    final exercise = vm.selectedExercise ?? vm.todaysExercise;
    final progress = (vm.targetReps > 0 ? vm.repCount / vm.targetReps : 0.0)
        .clamp(0.0, 1.0);
    final mq      = MediaQuery.of(context);
    final topPad  = mq.padding.top;
    final botPad  = mq.padding.bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final confirmed = await _confirmStop(context);
        if (confirmed && context.mounted) {
          vm.stopSession();
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [

            // ── [0] Camera — full screen bottom layer ─────────────────────
            Positioned.fill(
              child: _cameraReady
                  ? _buildCameraPreview()
                  : const ColoredBox(color: Colors.black),
            ),

            // ── [1] Top bar ───────────────────────────────────────────────
            Positioned(
              top: topPad + 8,
              left: 16,
              right: 16,
              child: _TopBar(
                exercise: exercise,
                onStop: () async {
                  HapticFeedback.lightImpact();
                  final confirmed = await _confirmStop(context);
                  if (confirmed && context.mounted) {
                    vm.stopSession();
                    Navigator.of(context).pop();
                  }
                },
              ),
            ),

            // ── [2] Mini-game — floating, no background, room to animate ─
            Positioned(
              top: topPad + 68,
              left: 0,
              right: 0,
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: ExerciseGameView(
                        gameType: exercise.gameType,
                        repCount: vm.repCount,
                        isIntense: _isGameIntense,
                        isFloating: true,
                      ),
                    ),
                    // +1 floats up from just above the character
                    Positioned(
                      top: -8,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: _FloatingPlus(generation: _floatingPlusGen),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── [3] Rep counter — upper-center (~37 % from top) ──────────
            Align(
              alignment: const Alignment(0, -0.26),
              child: _RepCounter(
                repCount: vm.repCount,
                targetReps: vm.targetReps,
              ),
            ),

            // ── [4] Mascot + speech bubble — bubble anchored to mascot ──
            Positioned(
              right: 16,
              bottom: botPad + 36,
              child: Stack(
                // 180×180 footprint; bubble overflows to the left via Clip.none
                clipBehavior: Clip.none,
                children: [
                  _MascotSideView(
                    loader: _mascotLoader,
                    onLoaded: _onMascotRiveLoaded,
                  ),
                  // Bubble: above-left of mascot head — tail points down-right
                  // right:100 → right edge is 80 px from stack left (extends left)
                  // bottom:145 → just above head area (~top-third of 180 px box)
                  Positioned(
                    right: 100,
                    bottom: 145,
                    child: _SpeechBubble(message: _mascotSpeech),
                  ),
                ],
              ),
            ),

            // ── [5] Progress bar — above system nav (safe area aware) ─────
            Positioned(
              bottom: botPad + 24,
              left: 0,
              right: 0,
              child: _ThinProgressBar(progress: progress),
            ),

          ],
        ),
      ),
    );
  }

  Future<bool> _confirmStop(BuildContext ctx) async {
    final result = await showDialog<bool>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.bgMid,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Stop exercise?',
            style: GoogleFonts.nunito(
                fontWeight: FontWeight.w800, color: Colors.white)),
        content: Text('Your progress will not be saved.',
            style: GoogleFonts.nunito(color: AppTheme.white60)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text('Keep going',
                style: GoogleFonts.nunito(
                    color: AppTheme.ctaGold,
                    fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text('Stop',
                style: GoogleFonts.nunito(
                    color: Colors.white54,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MASCOT SIDE VIEW  (right side, AR overlay)
// ─────────────────────────────────────────────────────────────────────────────

class _MascotSideView extends StatelessWidget {
  final FileLoader loader;
  final void Function(RiveLoaded) onLoaded;

  const _MascotSideView({required this.loader, required this.onLoaded});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 180,
      child: RiveWidgetBuilder(
        fileLoader: loader,
        stateMachineSelector: const StateMachineNamed('Animations'),
        dataBind: const AutoBind(),
        onLoaded: onLoaded,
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
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TOP BAR
// ─────────────────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final dynamic exercise;
  final VoidCallback onStop;

  const _TopBar({required this.exercise, required this.onStop});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Text(
            '${exercise.emoji}  ${exercise.name}',
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white70,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onStop,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24, width: 1),
              ),
              child: Text('✕',
                  style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white54)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SPEECH BUBBLE  (attaches above the mascot)
// ─────────────────────────────────────────────────────────────────────────────

class _SpeechBubble extends StatelessWidget {
  final String? message;
  const _SpeechBubble({this.message});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            // float up from slightly below on entry, slide back down on exit
            position: Tween<Offset>(
              begin: const Offset(0, 0.30),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.80, end: 1.0).animate(curved),
              alignment: Alignment.bottomRight, // grows from mascot-side corner
              child: child,
            ),
          ),
        );
      },
      child: (message != null && message!.isNotEmpty)
          ? _BubbleContent(key: ValueKey(message), text: message!)
          : const SizedBox.shrink(key: ValueKey('_empty')),
    );
  }
}

class _BubbleContent extends StatelessWidget {
  final String text;
  const _BubbleContent({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Rounded bubble body
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: const BoxConstraints(maxWidth: 156),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF2D2D4E),
            ),
            textAlign: TextAlign.center,
          ),
        ),
        // Tail: right-triangle with tip at bottom-right, pointing toward mascot
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 4),
            child: CustomPaint(
              size: const Size(14, 10),
              painter: _BubbleTailPainter(),
            ),
          ),
        ),
      ],
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Right-triangle: base runs along the top, tip at bottom-right.
    // When placed below the bubble's bottom-right corner, the tip points
    // diagonally down-right — toward the mascot head.
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)            // top-left of base
        ..lineTo(size.width, 0)   // top-right of base
        ..lineTo(size.width, size.height) // tip: straight down on right edge
        ..close(),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// REP COUNTER
// ─────────────────────────────────────────────────────────────────────────────

class _RepCounter extends StatefulWidget {
  final int repCount;
  final int targetReps;
  const _RepCounter({required this.repCount, required this.targetReps});

  @override
  State<_RepCounter> createState() => _RepCounterState();
}

class _RepCounterState extends State<_RepCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _bounceCtrl;
  late Animation<double> _scaleAnim;
  int _prevCount = 0;

  @override
  void initState() {
    super.initState();
    _prevCount = widget.repCount;
    _bounceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280));
    _scaleAnim = TweenSequence([
      TweenSequenceItem(
          tween: Tween<double>(begin: 1.0, end: 1.28)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 1),
      TweenSequenceItem(
          tween: Tween<double>(begin: 1.28, end: 1.0)
              .chain(CurveTween(curve: Curves.elasticOut)),
          weight: 2),
    ]).animate(_bounceCtrl);
  }

  @override
  void didUpdateWidget(_RepCounter old) {
    super.didUpdateWidget(old);
    if (widget.repCount != _prevCount) {
      _prevCount = widget.repCount;
      _bounceCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: RichText(
        text: TextSpan(children: [
          TextSpan(
            text: '${widget.repCount}',
            style: GoogleFonts.nunito(
              fontSize: 80,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1,
              shadows: [
                Shadow(
                  color: Colors.white.withValues(alpha: 0.25),
                  blurRadius: 24,
                ),
                Shadow(
                  color: AppTheme.ctaGold.withValues(alpha: 0.55),
                  blurRadius: 52,
                ),
              ],
            ),
          ),
          TextSpan(
            text: ' / ${widget.targetReps}',
            style: GoogleFonts.nunito(
              fontSize: 38,
              fontWeight: FontWeight.w600,
              color: Colors.white54,
              height: 1,
            ),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FLOATING +1
// ─────────────────────────────────────────────────────────────────────────────

class _FloatingPlus extends StatelessWidget {
  final int generation;
  const _FloatingPlus({required this.generation});

  @override
  Widget build(BuildContext context) {
    if (generation == 0) return const SizedBox.shrink();
    return TweenAnimationBuilder<double>(
      key: ValueKey(generation),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.linear,
      builder: (_, t, __) {
        final scale = t < 0.18 ? Curves.easeOut.transform(t / 0.18) : 1.0;
        final opacity = t < 0.20
            ? t / 0.20
            : t > 0.60
                ? (1.0 - t) / 0.40
                : 1.0;
        final dy = -Curves.easeOut.transform(t) * 68.0;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Text('+1',
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ctaGold,
                    shadows: [
                      Shadow(
                        color: AppTheme.ctaAmber.withValues(alpha: 0.9),
                        blurRadius: 10,
                      ),
                    ],
                  )),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// THIN PROGRESS BAR — edge-to-edge strip at the bottom of the screen
// ─────────────────────────────────────────────────────────────────────────────

class _ThinProgressBar extends StatelessWidget {
  final double progress;
  const _ThinProgressBar({required this.progress});

  Color _colorAt(double p) {
    if (p < 0.5) return Color.lerp(AppTheme.ctaGold, AppTheme.ctaAmber, p * 2)!;
    return Color.lerp(AppTheme.ctaAmber, AppTheme.successLight, (p - 0.5) * 2)!;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: progress),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (_, p, __) => LinearProgressIndicator(
        value: p,
        minHeight: 5,
        backgroundColor: Colors.white.withValues(alpha: 0.12),
        valueColor: AlwaysStoppedAnimation<Color>(_colorAt(p)),
      ),
    );
  }
}
