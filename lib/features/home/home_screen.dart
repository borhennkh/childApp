import 'package:flutter/material.dart';
import 'package:rive/rive.dart' hide Animation;

import '../adventure_hub/daily_adventure_hub_screen.dart';
import '../bonding/screens/daily_quests_screen.dart';
import '../bonding/screens/family_vault_screen.dart';
import '../bonding/widgets/level_badge.dart';
import '../draw/models/draw_config.dart';
import '../draw/presentation/screens/magic_draw_screen.dart';
import '../permissions/permissions_setup_screen.dart';
import '../settings/settings_screen.dart';
import '../story/screens/library_screen.dart';
import '../../core/services/character_service.dart';
import '../../core/services/native_monitoring_bridge.dart';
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
  bool _isSettingsPressed = false;
  bool _isDrawPressed = false;

  // ─────────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Listen for live changes (e.g. user switches in Settings while app is open).
    CharacterService.notifier.addListener(_onCharacterChanged);
    // Apply the persisted value immediately — addListener does NOT fire on attach.
    _mascot.setCharacter(CharacterService.notifier.value);

    // Gate the home screen behind the permissions setup if needed.
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowPermissionsSetup());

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

  Future<void> _maybeShowPermissionsSetup() async {
    if (!mounted) return;
    final results = await Future.wait([
      NativeMonitoringBridge.checkUsageAccess(),
      NativeMonitoringBridge.checkAccessibilityEnabled(),
      NativeMonitoringBridge.checkBatteryOptimizationIgnored(),
    ]);
    if (!mounted) return;
    final allGranted = results[0] && results[1] && results[2];
    if (!allGranted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const PermissionsSetupScreen(),
        ),
      );
    }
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

  void _onCharacterChanged() {
    _mascot.setCharacter(CharacterService.notifier.value);
  }

  @override
  void dispose() {
    CharacterService.notifier.removeListener(_onCharacterChanged);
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

          // ── Settings button (top-right) ────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 20,
            child: GestureDetector(
              onTapDown: (_) => setState(() => _isSettingsPressed = true),
              onTapUp: (_) => setState(() => _isSettingsPressed = false),
              onTapCancel: () => setState(() => _isSettingsPressed = false),
              onTap: () {
                _isOnTop = false;
                _mascot.pause();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SettingsScreen(),
                  ),
                ).then((_) {
                  _isOnTop = true;
                  _mascot.resume();
                });
              },
              child: AnimatedScale(
                scale: _isSettingsPressed ? 0.88 : 1.0,
                duration: _isSettingsPressed
                    ? const Duration(milliseconds: 80)
                    : const Duration(milliseconds: 380),
                curve: _isSettingsPressed ? Curves.easeIn : Curves.elasticOut,
                child: _buildSettingsButton(),
              ),
            ),
          ),

          // ── Library button (top-left) ────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 20,
            child: GestureDetector(
              onTap: () {
                _isOnTop = false;
                _mascot.pause();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    // We need the childId. For now we use the static child ID
                    builder: (_) => const StoryLibraryRouter(),
                  ),
                ).then((_) {
                  _isOnTop = true;
                  _mascot.resume();
                });
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFDE047), Color(0xFFEAB308)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEAB308).withOpacity(0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(Icons.menu_book_rounded, color: Colors.white, size: 26),
                ),
              ),
            ),
          ),

          // ── Magic Palette button (free draw, below Library) ──────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 16 + 52 + 14,
            left: 22,
            child: GestureDetector(
              onTapDown:   (_) => setState(() => _isDrawPressed = true),
              onTapUp:     (_) => setState(() => _isDrawPressed = false),
              onTapCancel: ()  => setState(() => _isDrawPressed = false),
              onTap: () {
                _isOnTop = false;
                _mascot.pause();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const MagicDrawScreen(
                      config: DrawConfig.freeExplore(),
                    ),
                  ),
                ).then((_) {
                  _isOnTop = true;
                  _mascot.resume();
                });
              },
              child: AnimatedScale(
                scale: _isDrawPressed ? 0.88 : 1.0,
                duration: _isDrawPressed
                    ? const Duration(milliseconds: 80)
                    : const Duration(milliseconds: 380),
                curve: _isDrawPressed ? Curves.easeIn : Curves.elasticOut,
                child: _buildMagicPaletteButton(),
              ),
            ),
          ),

          // ── Bonding (heart) → Family Vault (below Magic Palette) ─────
          Positioned(
            top: MediaQuery.of(context).padding.top + 16 + (52 + 14) * 2,
            left: 20,
            child: GestureDetector(
              onTap: () {
                _isOnTop = false;
                _mascot.pause();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FamilyVaultScreen(),
                  ),
                ).then((_) {
                  _isOnTop = true;
                  _mascot.resume();
                });
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFEC4899), Color(0xFFDB2777)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFDB2777).withOpacity(0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(Icons.favorite_rounded, color: Colors.white, size: 26),
                ),
              ),
            ),
          ),

          // ── Daily Quests (below Bonding) ─────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 16 + (52 + 14) * 3,
            left: 20,
            child: GestureDetector(
              onTap: () {
                _isOnTop = false;
                _mascot.pause();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const DailyQuestsScreen(),
                  ),
                ).then((_) {
                  _isOnTop = true;
                  _mascot.resume();
                });
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD97706).withOpacity(0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(Icons.task_alt_rounded, color: Colors.white, size: 26),
                ),
              ),
            ),
          ),

          // ── Level badge (top-right, below Settings) ──────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 16 + 52 + 14,
            right: 20,
            child: const LevelBadge(compact: true),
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
  // Settings button widget
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildSettingsButton() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF818CF8), Color(0xFF7C3AED)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.45),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Top-left highlight gleam
            Positioned(
              top: 5,
              left: 6,
              width: 28,
              height: 9,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.45),
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: Icon(
                Icons.settings_rounded,
                color: Colors.white.withOpacity(0.93),
                size: 26,
                shadows: [
                  Shadow(
                    color: Colors.black.withOpacity(0.22),
                    offset: const Offset(0, 1),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Magic Palette button (free draw entry)
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildMagicPaletteButton() {
    return AnimatedBuilder(
      animation: _glowAnim,
      builder: (_, __) {
        return Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFB7185), Color(0xFFF472B6), Color(0xFFFBBF24)],
              stops: [0.0, 0.55, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFB7185)
                    .withOpacity(0.45 + 0.20 * _glowAnim.value),
                blurRadius: 14 + 8 * _glowAnim.value,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Inner radial face
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(2.5),
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Color(0xFFFFC6D0),
                          Color(0xFFFB7185),
                          Color(0xFFBE185D),
                        ],
                        stops: [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              // Top-left gleam
              Positioned(
                top: 8,
                left: 9,
                width: 18,
                height: 7,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.55),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              // Palette icon
              Center(
                child: Icon(
                  Icons.palette_rounded,
                  size: 26,
                  color: Colors.white.withOpacity(0.95),
                  shadows: [
                    Shadow(
                      color: const Color(0xFFBE185D).withOpacity(0.55),
                      offset: const Offset(0, 1),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
              // Paint splotch dots — blue (30°), green (210°), yellow (270°)
              _paintSplotch(
                x: 28 + 22 * 0.866,
                y: 28 - 22 * 0.5,
                color: const Color(0xFF60A5FA),
              ),
              _paintSplotch(
                x: 28 + 22 * -0.866,
                y: 28 + 22 * 0.5,
                color: const Color(0xFF34D399),
              ),
              _paintSplotch(
                x: 28 + 22 * 0.0,
                y: 28 + 22 * 1.0,
                color: const Color(0xFFFACC15),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _paintSplotch({
    required double x,
    required double y,
    required Color color,
  }) {
    return Positioned(
      left: x - 4,
      top: y - 4,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: Colors.white.withOpacity(0.85), width: 1),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.55), blurRadius: 4),
          ],
        ),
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
        final pulseScale   = 1.0 + 0.03 * _glowAnim.value;

        return Transform.scale(
          scale: pulseScale,
          child: Transform.translate(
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
                          color: const Color(0xFFFFD166).withOpacity(glowOpacity * 1.8),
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
                      color: const Color(0xFFB45309),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF92400E).withOpacity(0.55),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: const Color(0xFFFFD166).withOpacity(0.35),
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
                          Color(0xFFFFE599),
                          Color(0xFFFFD166),
                          Color(0xFFF59E0B),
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
                                  color: const Color(0xFF7C2D12),
                                  size: 34,
                                  shadows: [
                                    Shadow(
                                      color: Colors.white.withOpacity(0.30),
                                      offset: const Offset(0, 1),
                                      blurRadius: 3,
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Start Adventure',
                                  style: TextStyle(
                                    color: const Color(0xFF7C2D12),
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    shadows: [
                                      Shadow(
                                        color: Colors.white.withOpacity(0.35),
                                        offset: const Offset(0, 1),
                                        blurRadius: 4,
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
          ), // Transform.translate
        ); // Transform.scale
      },
    );
  }
}
