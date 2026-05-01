import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/daily_progress_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/services/story_ai_service.dart';
import '../../core/theme/app_theme.dart';
import '../draw/presentation/screens/drawing_task_screen.dart';
import '../fitness/presentation/screens/sport_intro_screen.dart';
import '../story/screens/story_ai_router.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Screen-local palette — only values without an AppTheme equivalent
// ─────────────────────────────────────────────────────────────────────────────
class _Pal {
  // Lock / inactive state
  static const Color lockGrey   = Color(0xFF7A7599);
  static const Color amberLight = Color(0xFFFFEBAA); // active badge label

  // Amber tints (step node decorations)
  static const Color amberBrd   = Color(0x99FFB84D);
  static const Color amberBadge = Color(0x33FFB84D);
  static const Color amberSub   = Color(0xCCFFD68A);

  // Lock tints
  static const Color lockBrd    = Color(0x407A7599);
  static const Color lockSub    = Color(0x667A7599);
  static const Color lockBadge  = Color(0x14808099);
  static const Color lockDash   = Color(0x667A7599);
}

// ─────────────────────────────────────────────────────────────────────────────
// Data model
// ─────────────────────────────────────────────────────────────────────────────
enum StepStatus { active, done, locked }

class _AdventureStepData {
  final String emoji;
  final String label;
  final String sublabel;
  final StepStatus status;
  final int index;

  const _AdventureStepData({
    required this.emoji,
    required this.label,
    required this.sublabel,
    required this.status,
    required this.index,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Main screen
// ─────────────────────────────────────────────────────────────────────────────
class DailyAdventureHubScreen extends StatefulWidget {
  const DailyAdventureHubScreen({super.key});

  @override
  State<DailyAdventureHubScreen> createState() =>
      _DailyAdventureHubScreenState();
}

class _DailyAdventureHubScreenState extends State<DailyAdventureHubScreen>
    with TickerProviderStateMixin {

  // Entrance controllers
  late final AnimationController _headerCtrl;
  late final AnimationController _stepsCtrl;
  late final AnimationController _buttonCtrl;

  // Continuous ambient controllers
  late final AnimationController _glowPulseCtrl; // amber step glow
  late final AnimationController _scalePulseCtrl; // active step scale
  late final AnimationController _starCtrl;       // background star rotation
  late final AnimationController _shimmerCtrl;    // button shimmer

  // Entrance animations
  late final Animation<double> _headerFade;
  late final Animation<Offset>  _headerSlide;
  late final Animation<double> _stepsFade;
  late final Animation<Offset>  _stepsSlide;
  late final Animation<double> _buttonFade;
  late final Animation<Offset>  _buttonSlide;

  // Continuous animations
  late final Animation<double> _glowPulse;
  late final Animation<double> _scalePulse;
  late final Animation<double> _starRotate;

  bool _buttonPressed = false;
  DailyProgress? _progress;

  List<_AdventureStepData> get _steps {
    final p = _progress;
    if (p == null) {
      return const [
        _AdventureStepData(emoji: '📖', label: 'Story',    sublabel: 'Read & Listen',  status: StepStatus.active, index: 0),
        _AdventureStepData(emoji: '🎨', label: 'Drawing',  sublabel: 'Create with AI', status: StepStatus.locked, index: 1),
        _AdventureStepData(emoji: '⚽', label: 'Activity', sublabel: 'Get Moving!',    status: StepStatus.locked, index: 2),
      ];
    }
    final readingDone  = p.readingPhase  == ActivityPhase.done;
    final drawingDone  = p.drawingPhase  == ActivityPhase.done;
    final sportDone    = p.sportPhase    == ActivityPhase.done;
    return [
      _AdventureStepData(
        emoji: '📖', label: 'Story', sublabel: 'Read & Listen',
        status: readingDone ? StepStatus.done : StepStatus.active, index: 0,
      ),
      _AdventureStepData(
        emoji: '🎨', label: 'Drawing', sublabel: 'Create with AI',
        status: drawingDone ? StepStatus.done : (readingDone ? StepStatus.active : StepStatus.locked), index: 1,
      ),
      _AdventureStepData(
        emoji: '⚽', label: 'Activity', sublabel: 'Get Moving!',
        status: sportDone ? StepStatus.done : (drawingDone ? StepStatus.active : StepStatus.locked), index: 2,
      ),
    ];
  }

  String get _ctaLabel {
    final p = _progress;
    if (p == null) return 'Start Story';
    if (p.readingPhase != ActivityPhase.done) {
      return p.readingPhase == ActivityPhase.inProgress ? 'Continue Story' : 'Start Story';
    }
    if (p.drawingPhase != ActivityPhase.done) return 'Start Drawing';
    if (p.sportPhase   != ActivityPhase.done) return 'Start Activity';
    return 'Adventure Done!';
  }

  String get _ctaEmoji {
    final p = _progress;
    if (p == null) return '📖';
    if (p.readingPhase != ActivityPhase.done) return '📖';
    if (p.drawingPhase != ActivityPhase.done) return '🎨';
    if (p.sportPhase   != ActivityPhase.done) return '⚽';
    return '🌟';
  }

  bool get _ctaEnabled {
    final p = _progress;
    if (p == null) return true;
    return !(p.readingPhase == ActivityPhase.done &&
             p.drawingPhase == ActivityPhase.done &&
             p.sportPhase   == ActivityPhase.done);
  }

  @override
  void initState() {
    super.initState();

    // ── Entrance ────────────────────────────────────────────────────────────
    _headerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 750));
    _headerFade  = CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
    _headerSlide = Tween<Offset>(begin: const Offset(0, -0.30), end: Offset.zero)
        .animate(CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOutBack));

    _stepsCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _stepsFade  = CurvedAnimation(parent: _stepsCtrl, curve: Curves.easeOut);
    _stepsSlide = Tween<Offset>(begin: const Offset(0, 0.22), end: Offset.zero)
        .animate(CurvedAnimation(parent: _stepsCtrl, curve: Curves.easeOutCubic));

    _buttonCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
    _buttonFade  = CurvedAnimation(parent: _buttonCtrl, curve: Curves.easeOut);
    _buttonSlide = Tween<Offset>(begin: const Offset(0, 0.38), end: Offset.zero)
        .animate(CurvedAnimation(parent: _buttonCtrl, curve: Curves.easeOutBack));

    // ── Continuous ──────────────────────────────────────────────────────────
    _glowPulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _glowPulse = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _glowPulseCtrl, curve: Curves.easeInOut));

    _scalePulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat(reverse: true);
    _scalePulse = Tween<double>(begin: 1.00, end: 1.07)
        .animate(CurvedAnimation(parent: _scalePulseCtrl, curve: Curves.easeInOut));

    _starCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 30))
      ..repeat();
    _starRotate = Tween<double>(begin: 0, end: 2 * math.pi).animate(_starCtrl);

    _shimmerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600))
      ..repeat();

    // Staggered entrance sequence
    Future.delayed(const Duration(milliseconds: 60),  () { if (mounted) _headerCtrl.forward(); });
    Future.delayed(const Duration(milliseconds: 330), () { if (mounted) _stepsCtrl.forward(); });
    Future.delayed(const Duration(milliseconds: 600), () { if (mounted) _buttonCtrl.forward(); });

    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final svc     = DailyProgressService();
    var   p       = await svc.load();

    // Check if the parent has created a new session since the child last played.
    // If the backend's latest session ID differs from what we have locally,
    // reset all phases so the child sees the new adventure.
    final childId = context.read<AuthService>().childProfile?.id ?? '';
    if (childId.isNotEmpty) {
      try {
        final latest = await StoryAiService().getLatestSession(childId);
        final backendId = latest?['session_id'] as String?;
        if (backendId != null && backendId != p.sessionId) {
          await svc.reset();
          p = await svc.load();
        }
      } catch (_) {
        // network error — keep local state, don't block the hub
      }
    }

    if (mounted) setState(() => _progress = p);
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    _stepsCtrl.dispose();
    _buttonCtrl.dispose();
    _glowPulseCtrl.dispose();
    _scalePulseCtrl.dispose();
    _starCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // BUILD
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      body: Stack(
        children: [
          // Layer 1 – deep gradient
          _buildBackground(),
          // Layer 2 – radial spotlight meshes
          _buildSpotlights(size),
          // Layer 3 – floating blurred orbs
          _buildOrbs(size),
          // Layer 4 – rotating star field
          _buildStarField(size),
          // Layer 5 – content
          SafeArea(
            child: Column(
              children: [
                SizedBox(height: size.height * 0.050),
                _buildHeader(),
                SizedBox(height: size.height * 0.046),
                _buildJourneyPath(),
                const Spacer(),
                _buildCtaButton(size),
                SizedBox(height: size.height * 0.056),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Layer 1: background gradient ──────────────────────────────────────────
  Widget _buildBackground() {
    return const Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.30, 0.62, 0.88, 1.0],
            colors: [
              AppTheme.bgDeepest,
              AppTheme.bgDeep,
              AppTheme.bgMid,
              AppTheme.bgHigh,
              AppTheme.bgViolet,
            ],
          ),
        ),
      ),
    );
  }

  // ── Layer 2: radial spotlight halos ──────────────────────────────────────
  // These simulate "volumetric light" without actual shaders.
  Widget _buildSpotlights(Size size) {
    return Stack(
      children: [
        // Top-center celestial halo
        Positioned(
          top: -size.height * 0.08,
          left: size.width * 0.15,
          right: size.width * 0.15,
          child: _RadialHalo(
            width: size.width * 0.70,
            height: size.height * 0.40,
            color: const Color(0x0F6B5FC8), // indigo, very faint
          ),
        ),
        // Mid-left warm accent
        Positioned(
          top: size.height * 0.28,
          left: -size.width * 0.10,
          child: _RadialHalo(
            width: size.width * 0.60,
            height: size.width * 0.60,
            color: const Color(0x1490558A), // mauve
          ),
        ),
        // Bottom centre amber warmth under the button
        Positioned(
          bottom: -size.height * 0.05,
          left: size.width * 0.10,
          right: size.width * 0.10,
          child: _RadialHalo(
            width: size.width * 0.80,
            height: size.height * 0.28,
            color: const Color(0x1AC07A28), // warm gold
          ),
        ),
      ],
    );
  }

  // ── Layer 3: soft blurred floating orbs ──────────────────────────────────
  Widget _buildOrbs(Size size) {
    return Stack(
      children: [
        // Top-right indigo orb
        Positioned(
          top: size.height * 0.04,
          right: -size.width * 0.22,
          child: _BlurOrb(
            diameter: size.width * 0.70,
            color: const Color(0x3C4B3CB8),
          ),
        ),
        // Left-mid lavender orb
        Positioned(
          top: size.height * 0.32,
          left: -size.width * 0.20,
          child: _BlurOrb(
            diameter: size.width * 0.55,
            color: const Color(0x287B5FC8),
          ),
        ),
        // Bottom-right warm gold orb
        Positioned(
          bottom: size.height * 0.08,
          right: -size.width * 0.16,
          child: _BlurOrb(
            diameter: size.width * 0.52,
            color: const Color(0x1FF0901C),
          ),
        ),
        // Centre ambient mist
        Positioned(
          top: size.height * 0.38,
          left: size.width * 0.08,
          child: _BlurOrb(
            diameter: size.width * 0.84,
            color: const Color(0x143B5FCC),
          ),
        ),
      ],
    );
  }

  // ── Layer 4: slow rotating star burst ────────────────────────────────────
  Widget _buildStarField(Size size) {
    return AnimatedBuilder(
      animation: _starRotate,
      builder: (_, __) => Positioned(
        top: -size.width * 0.20,
        right: -size.width * 0.20,
        child: Transform.rotate(
          angle: _starRotate.value,
          child: _StarBurst(
            radius: size.width * 0.75,
            color: const Color(0x128B7FDB), // lavender, very faint
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return FadeTransition(
      opacity: _headerFade,
      child: SlideTransition(
        position: _headerSlide,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              // Eyebrow pill — glassy amber
              _GlassyPill(label: '✨  Daily Quest Unlocked'),
              const SizedBox(height: 16),

              // Title
              Text(
                "Today's Adventure",
                style: GoogleFonts.playfairDisplay(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.10,
                  letterSpacing: 0.6,
                  shadows: const [
                    Shadow(color: Color(0xAA8B7FDB), blurRadius: 28, offset: Offset(0, 5)),
                    Shadow(color: Color(0x554040CC), blurRadius: 48, offset: Offset(0, 10)),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              // Subtitle
              Text(
                "Let's begin your adventure",
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.white60,
                  letterSpacing: 0.3,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Journey path card ─────────────────────────────────────────────────────
  Widget _buildJourneyPath() {
    return FadeTransition(
      opacity: _stepsFade,
      child: SlideTransition(
        position: _stepsSlide,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Section label
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 14),
                child: Text(
                  'Y O U R   M I S S I O N   M A P',
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.white25,
                    letterSpacing: 3.2,
                  ),
                ),
              ),

              // Glassmorphism mission card
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 28, 18, 24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      // Layered glass fill: semi-transparent + inner top glow
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.18, 1.0],
                        colors: [
                          AppTheme.surfaceGlass,   // top bright edge
                          Color(0x12FFFFFF),        // mid glass body
                          Color(0x08FFFFFF),        // bottom fade
                        ],
                      ),
                      border: Border.all(color: AppTheme.white25, width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 40,
                          spreadRadius: 0,
                          offset: Offset(0, 10),
                        ),
                        // Inner top glow via extra shadow with positive inset-like trick
                        BoxShadow(
                          color: Color(0x1AFFFFFF),
                          blurRadius: 1,
                          spreadRadius: 0,
                          offset: Offset(0, -1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < _steps.length; i++) ...[
                          Expanded(
                            child: _AdventureStepWidget(
                              data: _steps[i],
                              glowPulse: _glowPulse,
                              scalePulse: _scalePulse,
                            ),
                          ),
                          if (i < _steps.length - 1) _buildConnector(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Encouragement hint
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      color: AppTheme.accentAmber, size: 13),
                  const SizedBox(width: 6),
                  Text(
                    'Complete each step to unlock the next',
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navigationInactive,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Dashed connector
  Widget _buildConnector() {
    return SizedBox(
      width: 26,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 30), // align with circle centres
          Row(
            children: List.generate(
              4,
              (i) => Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: _Pal.lockDash,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── CTA button ────────────────────────────────────────────────────────────
  Widget _buildCtaButton(Size size) {
    return FadeTransition(
      opacity: _buttonFade,
      child: SlideTransition(
        position: _buttonSlide,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: GestureDetector(
            onTapDown: (_) => setState(() => _buttonPressed = true),
            onTapUp: (_) => setState(() => _buttonPressed = false),
            onTapCancel: () => setState(() => _buttonPressed = false),
            onTap: !_ctaEnabled ? null : () async {
              SoundService.instance.play('StartActivites.wav');
              final p = _progress;
              if (p == null) return;

              if (p.readingPhase != ActivityPhase.done) {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const StoryAiRouter()),
                );
              } else if (p.drawingPhase != ActivityPhase.done) {
                final sessionId = p.sessionId;
                if (sessionId == null) return;
                // Fetch the world state from backend (fast DB read) to
                // reconstruct the drawing task description.
                final worldState = await StoryAiService().getWorldState(sessionId) ?? {};
                if (!mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DrawingTaskScreen(
                      sessionId: sessionId,
                      worldState: worldState,
                    ),
                  ),
                );
              } else if (p.sportPhase != ActivityPhase.done) {
                final childId =
                    context.read<AuthService>().childProfile?.id ?? '';
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SportIntroScreen(childId: childId),
                  ),
                );
              }

              if (mounted) await _loadProgress();
            },
            child: AnimatedScale(
              scale: _buttonPressed ? 0.93 : 1.0,
              duration: _buttonPressed
                  ? const Duration(milliseconds: 75)
                  : const Duration(milliseconds: 420),
              curve: _buttonPressed ? Curves.easeIn : Curves.elasticOut,
              child: _CtaButton(
                shimmerCtrl: _shimmerCtrl,
                size: size,
                label: _ctaLabel,
                emoji: _ctaEmoji,
                enabled: _ctaEnabled,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable: Glassy eyebrow pill
// ─────────────────────────────────────────────────────────────────────────────
class _GlassyPill extends StatelessWidget {
  final String label;
  const _GlassyPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(50),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            gradient: const LinearGradient(
              colors: [Color(0x2AFFE066), Color(0x12FFB635)],
            ),
            border: Border.all(color: const Color(0x40FFD68A), width: 1.1),
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.accentAmber,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable: Adventure Step Node
// ─────────────────────────────────────────────────────────────────────────────
class _AdventureStepWidget extends StatelessWidget {
  final _AdventureStepData data;
  final Animation<double> glowPulse;
  final Animation<double> scalePulse;

  const _AdventureStepWidget({
    required this.data,
    required this.glowPulse,
    required this.scalePulse,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = data.status == StepStatus.active;
    final isDone   = data.status == StepStatus.done;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Circle node ─────────────────────────────────────────────────────
        AnimatedBuilder(
          animation: Listenable.merge([glowPulse, scalePulse]),
          builder: (context, child) {
            final scale = isActive ? scalePulse.value : 1.0;
            return Transform.scale(
              scale: scale,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isDone
                      ? const RadialGradient(colors: [Color(0x3040D080), Color(0x0040C060)])
                      : isActive
                          ? RadialGradient(colors: [
                              Color.fromRGBO(255, 184, 77, 0.22 * glowPulse.value + 0.08),
                              const Color(0x00FFB84D),
                            ])
                          : const RadialGradient(colors: [Color(0x0F8080AA), Color(0x04808099)]),
                  border: Border.all(
                    color: isDone
                        ? const Color(0xFF40C070)
                        : isActive
                            ? Color.fromRGBO(255, 184, 77, 0.55 + 0.30 * glowPulse.value)
                            : _Pal.lockBrd,
                    width: isDone ? 2.0 : isActive ? 2.0 : 1.2,
                  ),
                  boxShadow: isDone
                      ? const [
                          BoxShadow(color: Color(0x4040D080), blurRadius: 16, spreadRadius: 2),
                          BoxShadow(color: Color(0x2020A050), blurRadius: 36, spreadRadius: 4),
                        ]
                      : isActive
                          ? [
                              BoxShadow(color: Color.fromRGBO(255, 190, 80, 0.26 * glowPulse.value), blurRadius: 14 + 10 * glowPulse.value),
                              BoxShadow(color: Color.fromRGBO(255, 150, 30, 0.14 * glowPulse.value), blurRadius: 36 + 12 * glowPulse.value, spreadRadius: 4),
                              const BoxShadow(color: Color(0x18FF9A00), blurRadius: 60, spreadRadius: 10),
                            ]
                          : null,
                ),
                child: child,
              ),
            );
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Emoji
              (isActive || isDone)
                  ? Text(data.emoji, style: const TextStyle(fontSize: 30))
                  : ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        0.33, 0.33, 0.33, 0, 0,
                        0.33, 0.33, 0.33, 0, 0,
                        0.33, 0.33, 0.33, 0, 0,
                        0,    0,    0,    0.45, 0,
                      ]),
                      child: Text(data.emoji, style: const TextStyle(fontSize: 30)),
                    ),

              // Done badge — green checkmark
              if (isDone)
                Positioned(
                  bottom: 4, right: 4,
                  child: Container(
                    width: 21, height: 21,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1B4332),
                      border: Border.all(color: const Color(0xFF40C070), width: 1.5),
                    ),
                    child: const Icon(Icons.check_rounded, size: 12, color: Color(0xFF40C070)),
                  ),
                ),

              // Lock badge — locked steps only
              if (!isActive && !isDone)
                Positioned(
                  bottom: 4, right: 4,
                  child: Container(
                    width: 21, height: 21,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1A1660),
                      border: Border.all(color: _Pal.lockBrd, width: 1.2),
                      boxShadow: const [BoxShadow(color: Color(0x30000000), blurRadius: 4, offset: Offset(0, 1))],
                    ),
                    child: const Icon(Icons.lock_rounded, size: 11, color: _Pal.lockGrey),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 11),

        // Label
        Text(
          data.label,
          style: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: isDone ? const Color(0xFF6EE89A) : isActive ? Colors.white : _Pal.lockGrey,
            letterSpacing: 0.3,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),

        // Sub-label
        Text(
          data.sublabel,
          style: GoogleFonts.nunito(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: isDone ? const Color(0x9940C070) : isActive ? _Pal.amberSub : _Pal.lockSub,
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 9),

        // Status badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            color: isDone
                ? const Color(0x2040C070)
                : isActive ? _Pal.amberBadge : _Pal.lockBadge,
            border: Border.all(
              color: isDone
                  ? const Color(0x8040C070)
                  : isActive ? _Pal.amberBrd : _Pal.lockBrd,
              width: 1,
            ),
          ),
          child: Text(
            isDone ? 'DONE' : isActive ? 'START' : 'LOCKED',
            style: GoogleFonts.nunito(
              fontSize: 8,
              fontWeight: FontWeight.w900,
              color: isDone ? const Color(0xFF40C070) : isActive ? _Pal.amberLight : _Pal.lockGrey,
              letterSpacing: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable: CTA Button
// ─────────────────────────────────────────────────────────────────────────────
class _CtaButton extends StatelessWidget {
  final AnimationController shimmerCtrl;
  final Size size;
  final String label;
  final String emoji;
  final bool enabled;

  const _CtaButton({
    required this.shimmerCtrl,
    required this.size,
    required this.label,
    required this.emoji,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    const double faceH  = 80.0;   // taller than before
    const double depthH = 7.0;

    return SizedBox(
      height: faceH + depthH,
      child: AnimatedBuilder(
        animation: shimmerCtrl,
        builder: (context, _) {
          final shimmerX = -1.1 + 2.3 * shimmerCtrl.value;
          return Stack(
            children: [
              // ── Bottom depth layer ───────────────────────────────────────
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: faceH,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(40),
                    color: const Color(0xFF7A3D00),
                    boxShadow: const [
                      // Warm amber bloom
                      BoxShadow(
                        color: Color(0x55FFB84D),
                        blurRadius: 36,
                        spreadRadius: 2,
                        offset: Offset(0, 8),
                      ),
                      // Cool purple counter-shadow for depth
                      BoxShadow(
                        color: Color(0x303030AA),
                        blurRadius: 20,
                        spreadRadius: 0,
                        offset: Offset(0, 16),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Button face ──────────────────────────────────────────────
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: faceH,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(40),
                  child: Stack(
                    children: [
                      // Base gradient
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-0.5, -1.0),
                            end: Alignment(0.5, 1.0),
                            stops: [0.0, 0.45, 1.0],
                            colors: [
                              AppTheme.ctaGold,    // warm lemon top
                              AppTheme.ctaAmber,   // amber mid
                              AppTheme.ctaBurnt,   // deep orange base
                            ],
                          ),
                        ),
                        child: SizedBox.expand(),
                      ),

                      // Bottom darkening rim
                      const Positioned(
                        bottom: 0, left: 0, right: 0, height: 22,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x00000000),
                                Color(0x2A000000),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Top highlight gleam bar
                      Positioned(
                        top: 7,
                        left: 20,
                        width: size.width * 0.28,
                        height: 11,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(Radius.circular(20)),
                            gradient: LinearGradient(
                              colors: [
                                Color(0xAAFFFFFF),
                                Color(0x00FFFFFF),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Animated shimmer sweep
                      Positioned.fill(
                        child: FractionalTranslation(
                          translation: Offset(shimmerX, 0),
                          child: FractionallySizedBox(
                            widthFactor: 0.28,
                            alignment: Alignment.centerLeft,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0x00FFFFFF),
                                    const Color(0x45FFFFFF),
                                    const Color(0x00FFFFFF),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Label
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(emoji, style: const TextStyle(fontSize: 28)),
                            const SizedBox(width: 12),
                            Text(
                              label,
                              style: GoogleFonts.nunito(
                                fontSize: 23,
                                fontWeight: FontWeight.w900,
                                color: enabled
                                    ? const Color(0xFF3A1800)
                                    : const Color(0xFF7A6050),
                                letterSpacing: 0.5,
                                shadows: const [
                                  Shadow(
                                    color: Color(0x40FFFFFF),
                                    blurRadius: 6,
                                    offset: Offset(0, 1),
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
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper: Radial spotlight halo (box with radial gradient, no blur needed)
// ─────────────────────────────────────────────────────────────────────────────
class _RadialHalo extends StatelessWidget {
  final double width;
  final double height;
  final Color color;

  const _RadialHalo({
    required this.width,
    required this.height,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [color, Colors.transparent],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper: Blurred floating orb
// ─────────────────────────────────────────────────────────────────────────────
class _BlurOrb extends StatelessWidget {
  final double diameter;
  final Color color;

  const _BlurOrb({required this.diameter, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, Colors.transparent],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper: Star burst (custom painter)
// ─────────────────────────────────────────────────────────────────────────────
class _StarBurst extends StatelessWidget {
  final double radius;
  final Color color;

  const _StarBurst({required this.radius, required this.color});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(radius, radius), painter: _StarPainter(color));
}

class _StarPainter extends CustomPainter {
  final Color color;
  _StarPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = color;

    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    // Spokes
    for (int i = 0; i < 16; i++) {
      final a = (i / 16) * 2 * math.pi;
      canvas.drawLine(c, Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a)), paint);
    }
    // Concentric rings (3 of them, fading out)
    for (int k = 1; k <= 3; k++) {
      canvas.drawCircle(c, r * (k / 3), paint);
    }
    // Dot sparkles
    for (int i = 0; i < 24; i++) {
      final a    = (i / 24) * 2 * math.pi;
      final dist = r * ((i % 3 == 0) ? 0.50 : (i % 3 == 1) ? 0.76 : 0.33);
      canvas.drawCircle(
          Offset(c.dx + dist * math.cos(a), c.dy + dist * math.sin(a)), 1.6, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.color != color;
}
