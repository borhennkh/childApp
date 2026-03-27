import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' hide Animation;
import '../draw/presentation/screens/magic_draw_screen.dart';
import '../adventure_hub/daily_adventure_hub_screen.dart';

/// Home page with Rive animated mascot character.
/// Uses Data Binding (ViewModel) to fire triggers:
/// anim_wave, anim_happy, anim_sad, anim_angry, anim_idle, etc.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with TickerProviderStateMixin {
  late final FileLoader _fileLoader;

  // ViewModel trigger references
  ViewModelInstanceTrigger? _waveTrigger;
  ViewModelInstanceTrigger? _happyTrigger;
  ViewModelInstanceTrigger? _sadTrigger;
  ViewModelInstanceTrigger? _angryTrigger;
  ViewModelInstanceTrigger? _idleTrigger;

  bool _triggersReady = false;
  bool _isButtonPressed = false;

  // ── Button idle animations ───────────────────────────────────────────────
  late final AnimationController _floatCtrl;   // gentle up-down bob
  late final AnimationController _glowCtrl;    // contact shadow pulse
  late final AnimationController _shimmerCtrl; // highlight sweep

  late final Animation<double> _floatAnim;
  late final Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _fileLoader = FileLoader.fromAsset(
      'assets/mascots.riv',
      riveFactory: Factory.rive,
    );

    // Float: 2.4 s gentle sine bob
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _floatAnim = CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut);

    // Glow pulse: 1.8 s shadow breathe
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glowAnim = CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut);

    // Shimmer sweep: 3.2 s looping left→right gleam
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _fileLoader.dispose();
    _floatCtrl.dispose();
    _glowCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  /// Called when the RiveWidgetBuilder finishes loading.
  /// Grabs ViewModel trigger references via Data Binding.
  void _onRiveLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) {
      debugPrint('❌ No ViewModelInstance found');
      return;
    }

    _waveTrigger = vmi.trigger('anim_wave');
    _happyTrigger = vmi.trigger('anim_happy');
    _sadTrigger = vmi.trigger('anim_sad');
    _angryTrigger = vmi.trigger('anim_angry');
    _idleTrigger = vmi.trigger('anim_idle');

    // Set FaceEmotion to Happy so the character always shows the happy face
    final faceEmotion = vmi.enumerator('FaceEmotion');
    if (faceEmotion != null) {
      faceEmotion.value = 'Happy';
      debugPrint('😊 FaceEmotion set to Happy');
    } else {
      debugPrint('⚠️ FaceEmotion property not found');
    }

    _triggersReady = true;

    debugPrint('✅ Rive ViewModel triggers loaded: '
        'wave=${_waveTrigger != null}, '
        'happy=${_happyTrigger != null}, '
        'sad=${_sadTrigger != null}, '
        'angry=${_angryTrigger != null}, '
        'idle=${_idleTrigger != null}');

    // Auto-wave on first load, then return to idle
    // Small delay to ensure state machine is fully ready
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_waveTrigger != null) {
        _waveTrigger!.trigger();
        debugPrint('👋 Auto-triggered wave animation');
        
        // Return to idle after wave animation completes
        Timer(const Duration(milliseconds: 2500), () {
          _idleTrigger?.trigger();
          debugPrint('🔄 Returned to idle after wave');
        });
      }
    });
  }

  Widget _buildAdventureButton(Size size) {
    // buttonHeight = face height; depthSize = visible chunky bottom edge
    const double buttonHeight = 78.0;
    const double depthSize = 9.0;

    return AnimatedBuilder(
      animation: Listenable.merge([_floatAnim, _glowAnim, _shimmerCtrl]),
      builder: (context, _) {
        // Float: ±6 px vertical bob
        final floatOffset = -6.0 * _floatAnim.value;

        // Glow: contact shadow opacity breathes 0.12 ↔ 0.26
        final glowOpacity = 0.12 + 0.14 * _glowAnim.value;

        // Glow: contact shadow blur grows 28 ↔ 44
        final glowBlur = 28.0 + 16.0 * _glowAnim.value;

        // Shimmer: gleam strip slides from left to right across the face
        // _shimmerCtrl goes 0→1; keep it in a narrow -0.8→1.2 range
        final shimmerX = -0.8 + 2.0 * _shimmerCtrl.value;

        return Transform.translate(
          offset: Offset(0, floatOffset),
          child: SizedBox(
            width: size.width * 0.73,
            height: buttonHeight + depthSize,
            child: Stack(
              children: [
                // ── Carpet contact shadow (breathes with glow anim) ──────
                Positioned(
                  bottom: -6,
                  left: size.width * 0.04,
                  right: size.width * 0.04,
                  height: 28,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(50),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(glowOpacity),
                          blurRadius: glowBlur,
                          spreadRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Bottom depth layer ───────────────────────────────────
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: buttonHeight,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(46),
                      color: const Color(0xFF2580B3),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1A6A9A).withOpacity(0.50),
                          blurRadius: 20,
                          spreadRadius: 0,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: const Color(0xFFFFF0A0).withOpacity(0.28),
                          blurRadius: 34,
                          spreadRadius: 6,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Button face ──────────────────────────────────────────
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: buttonHeight,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(46),
                      gradient: const LinearGradient(
                        begin: Alignment(-0.7, -1.0),
                        end: Alignment(0.5, 1.0),
                        stops: [0.0, 0.46, 1.0],
                        colors: [
                          Color(0xFFAEE6FF),
                          Color(0xFF6CC6F5),
                          Color(0xFF3DA7DC),
                        ],
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(46),
                      child: Stack(
                        children: [
                          // ── Bottom-edge inner darkening ────────────────
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            height: 22,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(46),
                                  bottomRight: Radius.circular(46),
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withOpacity(0.0),
                                    Colors.black.withOpacity(0.13),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // ── Shimmer sweep gleam ────────────────────────
                          // A narrow warm-white bar slides across the face
                          // using the animated shimmerX position.
                          Positioned.fill(
                            child: FractionalTranslation(
                              translation: Offset(shimmerX, 0),
                              child: FractionallySizedBox(
                                widthFactor: 0.35,
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Colors.white.withOpacity(0.0),
                                        const Color(0xFFFFF6D5)
                                            .withOpacity(0.38),
                                        Colors.white.withOpacity(0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // ── Static top-left highlight gleam ───────────
                          Positioned(
                            top: 7,
                            left: 14,
                            width: size.width * 0.32,
                            height: 14,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    const Color(0xFFFFF6D5).withOpacity(0.72),
                                    const Color(0xFFFFF6D5).withOpacity(0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // ── Label + icon ───────────────────────────────
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.rocket_launch_rounded,
                                  color: Colors.white.withOpacity(0.92),
                                  size: 34,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withOpacity(0.18),
                                      offset: const Offset(0, 2),
                                      blurRadius: 5,
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Start Adventure',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withOpacity(0.20),
                                        offset: const Offset(0, 2),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _fireEmotion(ViewModelInstanceTrigger? t) {
    if (!_triggersReady || t == null) return;
    t.trigger();
    debugPrint('🎭 Fired trigger');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    
    // Mascot sizing and positioning
    final mascotWidth = 322.0; // 15% bigger (280 * 1.15)
    final mascotBottom = size.height * 0.35; // Position on background's carpet

    return Scaffold(
      body: Stack(
        children: [
          // Background image - full screen (includes the room carpet)
          Positioned.fill(
            child: Image.asset(
              'lib/assets/backgrounds/day/day_room_bg.png',
              fit: BoxFit.fill,
            ),
          ),

          // Mascot character - standing on the background's carpet
          Positioned(
            bottom: mascotBottom,
            left: (size.width - mascotWidth) / 2,
            child: GestureDetector(
              onTap: () {
                debugPrint('🖱️ Mascot tapped!');
                _fireEmotion(_waveTrigger);
              },
              child: SizedBox(
                width: mascotWidth,
                height: mascotWidth,
                child: RiveWidgetBuilder(
                  fileLoader: _fileLoader,
                  stateMachineSelector: const StateMachineNamed('Animations'),
                  dataBind: const AutoBind(),
                  onLoaded: _onRiveLoaded,
                  builder: (context, state) {
                    if (state is RiveLoaded) {
                      return RiveWidget(
                        controller: state.controller,
                        fit: Fit.contain,
                      );
                    }
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Bottom carpet overlay - FIXED at bottom for button placement
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: size.height * 0.3,
            child: Image.asset(
              'lib/assets/backgrounds/day/day_bottom_carpet.png',
              fit: BoxFit.cover,
            ),
          ),

          // Start Adventure button — rests on the oval carpet
          Positioned(
            bottom: size.height * 0.09,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTapDown: (_) =>
                    setState(() => _isButtonPressed = true),
                onTapUp: (_) =>
                    setState(() => _isButtonPressed = false),
                onTapCancel: () =>
                    setState(() => _isButtonPressed = false),
                onTap: () {
                  debugPrint('🎮 Start Adventure tapped!');
                  _fireEmotion(_happyTrigger);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DailyAdventureHubScreen(),
                    ),
                  );
                },
                child: AnimatedScale(
                  scale: _isButtonPressed ? 0.93 : 1.0,
                  // Quick snap down; elastic spring back on release
                  duration: _isButtonPressed
                      ? const Duration(milliseconds: 95)
                      : const Duration(milliseconds: 420),
                  curve: _isButtonPressed
                      ? Curves.easeIn
                      : Curves.elasticOut,
                  child: _buildAdventureButton(size),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
