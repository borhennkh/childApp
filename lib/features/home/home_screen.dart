import 'package:flutter/material.dart';
import 'package:rive/rive.dart' hide Animation;

import '../adventure_hub/daily_adventure_hub_screen.dart';
import '../../core/services/sound_service.dart';
import 'mascot_controller.dart';
import 'mascot_vfx.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // ── Rive file loader ──────────────────────────────────────────────────────
  late final FileLoader _fileLoader;

  // ── Mascot brain ──────────────────────────────────────────────────────────
  final MascotController _mascot = MascotController();

  // True only when this screen is the top-most route.
  // Guards _mascot.resume() so lifecycle "app foregrounded" events cannot
  // restart the brain timer while the user is on a deeper screen.
  bool _isOnTop = true;

  // ── Button idle animations ────────────────────────────────────────────────
  late final AnimationController _floatCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _shimmerCtrl;
  late final Animation<double> _floatAnim;
  late final Animation<double> _glowAnim;

  bool _isButtonPressed = false;

  // ─────────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _fileLoader = FileLoader.fromAsset(
      'assets/mascots.riv',
      riveFactory: Factory.rive,
    );

    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _floatAnim = CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut);

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glowAnim = CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut);

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode both background images into Flutter's image cache so they're
    // ready instantly on first paint and on every return from a sub-screen.
    precacheImage(
      const AssetImage('lib/assets/backgrounds/day/day_room_bg.png'),
      context,
    );
    precacheImage(
      const AssetImage('lib/assets/backgrounds/day/day_bottom_carpet.png'),
      context,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _mascot.pause();
    } else if (state == AppLifecycleState.resumed && _isOnTop) {
      // Only resume if home is the visible screen.
      // Without this guard, foregrounding the app from Story/Hub/Draw
      // would restart the brain timer even though home is not visible.
      _mascot.resume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mascot.dispose();
    _fileLoader.dispose();
    _floatCtrl.dispose();
    _glowCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    const mascotWidth = 322.0;
    final mascotBottom = size.height * 0.35;

    return Scaffold(
      // Matches the dominant sky color of day_room_bg.png —
      // prevents a white flash if the image takes one frame to appear.
      backgroundColor: const Color(0xFF87CEEB),
      body: Stack(
        children: [
          // ── Background ─────────────────────────────────────────────────
          Positioned.fill(
            child: Image.asset(
              'lib/assets/backgrounds/day/day_room_bg.png',
              fit: BoxFit.fill,
            ),
          ),

          // ── Mascot + VFX (aura behind, particles in front) ────────────
          Positioned(
            bottom: mascotBottom,
            left: (size.width - mascotWidth) / 2,
            child: MascotVfxLayer(
              moodNotifier: _mascot.moodNotifier,
              mascotSize:   mascotWidth,
              child: GestureDetector(
                onTap: _mascot.onTap,
                child: RiveWidgetBuilder(
                  fileLoader: _fileLoader,
                  stateMachineSelector:
                      const StateMachineNamed('Animations'),
                  dataBind: const AutoBind(),
                  onLoaded: _mascot.onRiveLoaded,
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

          // ── Bottom carpet overlay ───────────────────────────────────────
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

          // ── Start Adventure button ──────────────────────────────────────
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
                  _isOnTop = false;
                  _mascot.pause();
                  SoundService.instance.play('startAdventure.wav');
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DailyAdventureHubScreen(),
                    ),
                  ).then((_) {
                    _isOnTop = true;
                    _mascot.resume();
                  });
                },
                child: AnimatedScale(
                  scale: _isButtonPressed ? 0.93 : 1.0,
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

  // ─────────────────────────────────────────────────────────────────────────
  // Adventure button widget
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildAdventureButton(Size size) {
    const double buttonHeight = 78.0;
    const double depthSize = 9.0;

    return AnimatedBuilder(
      animation: Listenable.merge([_floatAnim, _glowAnim, _shimmerCtrl]),
      builder: (context, _) {
        final floatOffset  = -6.0 * _floatAnim.value;
        final glowOpacity  = 0.12 + 0.14 * _glowAnim.value;
        final glowBlur     = 28.0 + 16.0 * _glowAnim.value;
        final shimmerX     = -0.8 + 2.0 * _shimmerCtrl.value;

        return Transform.translate(
          offset: Offset(0, floatOffset),
          child: SizedBox(
            width: size.width * 0.73,
            height: buttonHeight + depthSize,
            child: Stack(
              children: [
                // Contact shadow (breathes)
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

                // Depth layer (chunky bottom edge)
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

                // Button face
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
                          // Bottom-edge inner darkening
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

                          // Shimmer sweep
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

                          // Top-left highlight gleam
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

                          // Label + icon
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
}
