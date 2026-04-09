import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────────────────────────────────────────────
class StoryPageData {
  final String? assetImage;
  final String text;
  final String? emphasisWord;

  const StoryPageData({
    this.assetImage,
    required this.text,
    this.emphasisWord,
  });
}

// All palette tokens sourced from AppTheme.

// ─────────────────────────────────────────────────────────────────────────────
// SAMPLE STORY
// ─────────────────────────────────────────────────────────────────────────────
const _samplePages = [
  StoryPageData(
    text: 'Once upon a time, a tiny star fell from the sky — and landed right in Maya\'s garden.',
    emphasisWord: 'Maya\'s',
  ),
  StoryPageData(
    text: 'The star hummed softly and glowed with warm golden light, filling the garden with magic.',
    emphasisWord: 'magic',
  ),
  StoryPageData(
    text: '"Don\'t be afraid," whispered the star. "I\'m lost. Can you help me find my way home?"',
    emphasisWord: 'home',
  ),
  StoryPageData(
    text: 'Maya smiled and held out her hand. Together, they would journey through the night sky.',
    emphasisWord: 'Together',
  ),
  StoryPageData(
    text: 'And so their adventure began — one step, one star, one story at a time.',
    emphasisWord: 'adventure',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class StoryScreen extends StatefulWidget {
  final List<StoryPageData> pages;
  final String storyTitle;
  final VoidCallback? onFinished;

  const StoryScreen({
    super.key,
    this.pages = _samplePages,
    this.storyTitle = 'The Fallen Star',
    this.onFinished,
  });

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen>
    with TickerProviderStateMixin {

  // ─── Page state ──────────────────────────────────────────────────────────
  int  _currentPage    = 0;
  bool _showCompletion = false;
  bool get _isLastPage => _currentPage >= widget.pages.length - 1;

  // PageController drives the horizontal book-flip transition
  late final PageController _pageCtrl;

  // ─── Ambient / background ─────────────────────────────────────────────────
  late final AnimationController _bgCtrl;
  late final AnimationController _sparkleCtrl;
  late final Animation<double>   _bgFloat;
  late final Animation<double>   _sparkle;

  // ─── Ken-Burns (continuous, independent of page) ──────────────────────────
  late final AnimationController _kbCtrl;
  late final Animation<double>   _kbAnim;

  // ─── Completion screen ────────────────────────────────────────────────────
  late final AnimationController _completionCtrl;

  // ─── Tap hint pulse (shown until first interaction) ───────────────────────
  late final AnimationController _hintCtrl;
  late final AnimationController _hintGlowCtrl;
  bool _hintDismissed = false;

  // ─── Transition lock (prevents double-taps mid-animation) ────────────────
  bool _transitioning = false;

  // ─── Page-turn sound cooldown ─────────────────────────────────────────────
  DateTime _lastPageSound = DateTime(0);

  @override
  void initState() {
    super.initState();

    _pageCtrl = PageController();
    // Sync _currentPage whenever the PageView settles on a new page
    _pageCtrl.addListener(_onPageScrolled);

    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 9))
      ..repeat(reverse: true);
    _bgFloat = CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut);

    _sparkleCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 5))
      ..repeat();
    _sparkle = CurvedAnimation(parent: _sparkleCtrl, curve: Curves.linear);

    _kbCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);
    _kbAnim = Tween<double>(begin: 1.0, end: 1.055).animate(
        CurvedAnimation(parent: _kbCtrl, curve: Curves.easeInOut));

    _completionCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));

    _hintCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
    _hintGlowCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _onPageScrolled() {
    final page = _pageCtrl.page?.round() ?? 0;
    if (page != _currentPage) {
      setState(() {
        _currentPage = page;
        _transitioning = false;
      });
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pageCtrl.removeListener(_onPageScrolled);
    _pageCtrl.dispose();
    _bgCtrl.dispose();
    _sparkleCtrl.dispose();
    _kbCtrl.dispose();
    _completionCtrl.dispose();
    _hintCtrl.dispose();
    _hintGlowCtrl.dispose();
    super.dispose();
  }

  // ─── Navigation ───────────────────────────────────────────────────────────

  void _playPageTurnSound() {
    final now = DateTime.now();
    if (now.difference(_lastPageSound).inMilliseconds < 600) return;
    _lastPageSound = now;
    SoundService.instance.playSfx('story/swipe.wav');   // _sfxPlayer
    Future.delayed(const Duration(milliseconds: 100), () {
      SoundService.instance.play('story/sparkle.wav');  // _mainPlayer — no conflict
    });
  }

  void _handleNext() {
    if (_showCompletion || _transitioning) return;
    HapticFeedback.lightImpact();
    if (!_hintDismissed) setState(() => _hintDismissed = true);

    if (_isLastPage) {
      // Small rhythm delay before conclusion screen appears
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        setState(() => _showCompletion = true);
        _completionCtrl.forward();
        SoundService.instance.play('completitionScreen.wav');
      });
    } else {
      _playPageTurnSound();
      setState(() => _transitioning = true);
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 440),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _handlePrev() {
    if (_showCompletion || _transitioning) return;
    if (_currentPage == 0) {
      HapticFeedback.lightImpact();
      Navigator.of(context).pop();
      return;
    }
    HapticFeedback.lightImpact();
    setState(() => _transitioning = true);
    _pageCtrl.previousPage(
      duration: const Duration(milliseconds: 440),
      curve: Curves.easeInOutCubic,
    );
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: Stack(
        children: [
          // Layer 1 — non-interactive ambient environment
          IgnorePointer(
            child: Stack(
              children: [
                _buildBackground(),
                _buildOrbs(size),
                _buildDepthShapes(size),
                AnimatedBuilder(
                  animation: _sparkle,
                  builder: (_, __) => CustomPaint(
                    size: size,
                    painter: _SparklePainter(_sparkle.value),
                  ),
                ),
              ],
            ),
          ),

          // Layer 2 — story content (PageView handles the book-flip slide)
          if (!_showCompletion) _buildPageView(size),
          if (_showCompletion)  _buildCompletion(size),

          // Layer 3 — chrome (top bar, dots, hint)
          if (!_showCompletion) _buildTopBar(),
          if (!_showCompletion) _buildProgressDots(),
          if (!_showCompletion && !_hintDismissed) _buildTapHint(),

          // Layer 4 — split tap zones (topmost, translucent so chrome still fires)
          if (!_showCompletion)
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _handlePrev,
                    behavior: HitTestBehavior.translucent,
                    child: const SizedBox.expand(),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: _handleNext,
                    behavior: HitTestBehavior.translucent,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ─── PageView ─────────────────────────────────────────────────────────────
  /// The PageView IS the page-turn transition.
  /// Each page is a self-contained card that runs its own reveal on mount.
  Widget _buildPageView(Size size) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          top: size.height * 0.092,
          bottom: size.height * 0.092,
          left: 18,
          right: 18,
        ),
        child: PageView.builder(
          controller: _pageCtrl,
          // Disable swipe — taps only (prevents accidental swipes on kids' app)
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.pages.length,
          itemBuilder: (context, index) => _StorybookCard(
            key: ValueKey(index),
            size: size,
            page: widget.pages[index],
            kbAnim: _kbAnim,
          ),
        ),
      ),
    );
  }

  // ─── Background ───────────────────────────────────────────────────────────
  Widget _buildBackground() {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.28, 0.55, 0.80, 1.0],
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

  // ─── Drifting orbs ────────────────────────────────────────────────────────
  Widget _buildOrbs(Size size) {
    return AnimatedBuilder(
      animation: _bgFloat,
      builder: (_, __) {
        final dy = 18.0 * _bgFloat.value;
        return Stack(
          children: [
            Positioned(
              top: size.height * 0.04 - dy,
              left: -size.width * 0.22,
              child: _Orb(d: size.width * 0.72, color: const Color(0x224B3CB8)),
            ),
            Positioned(
              top: size.height * 0.25 + dy * 0.5,
              right: -size.width * 0.24,
              child: _Orb(d: size.width * 0.60, color: const Color(0x1B3B5ECC)),
            ),
            Positioned(
              bottom: size.height * 0.06 - dy * 0.3,
              left: size.width * 0.08,
              right: size.width * 0.08,
              child: _Orb(d: size.width * 0.84, color: const Color(0x12D4821A)),
            ),
            Positioned(
              top: size.height * 0.55 + dy * 0.4,
              left: size.width * 0.02,
              child: _Orb(d: size.width * 0.30, color: const Color(0x168833CC)),
            ),
            Positioned(
              top: size.height * 0.12 - dy * 0.2,
              right: size.width * 0.05,
              child: _Orb(d: size.width * 0.25, color: const Color(0x12FFD07A)),
            ),
          ],
        );
      },
    );
  }

  // ─── Blurred depth shapes ─────────────────────────────────────────────────
  Widget _buildDepthShapes(Size size) {
    return AnimatedBuilder(
      animation: _bgFloat,
      builder: (_, __) {
        final t = _bgFloat.value;
        return Stack(
          children: [
            Positioned(
              top: size.height * 0.18 + 12 * t,
              right: size.width * 0.08 - 8 * t,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  width: 100, height: 100,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x1AFF54C8),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: size.height * 0.22 - 10 * t,
              left: size.width * 0.06 + 6 * t,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                child: Container(
                  width: 120, height: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x1440E0D0),
                  ),
                ),
              ),
            ),
            Positioned(
              top: size.height * 0.48 + 8 * t,
              right: size.width * 0.03,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  width: 80, height: 80,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x10FFD07A),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Top bar ──────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Positioned(
      top: 0, left: 0, right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Navigator.of(context).pop();
                },
                child: Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.white08,
                    border: Border.all(color: AppTheme.touchFeedback, width: 1),
                    boxShadow: const [
                      BoxShadow(color: Color(0x25000000), blurRadius: 8),
                    ],
                  ),
                  child: const Icon(
                      Icons.arrow_back_ios_new_rounded, size: 16, color: AppTheme.white80),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.storyTitle,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 15, fontWeight: FontWeight.w600,
                    color: AppTheme.white60, letterSpacing: 0.4,
                  ),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: AppTheme.white08,
                  border: Border.all(color: AppTheme.touchFeedback, width: 1),
                ),
                child: Text(
                  '${_currentPage + 1} / ${widget.pages.length}',
                  style: GoogleFonts.nunito(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: AppTheme.white60, letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Progress dots ────────────────────────────────────────────────────────
  Widget _buildProgressDots() {
    return Positioned(
      bottom: 0, left: 0, right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.pages.length, (i) {
              final active = i == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 28 : 7,
                height: active ? 9 : 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  gradient: active
                      ? const LinearGradient(
                          colors: [Color(0xFFFFE08A), Color(0xFFFFAA30)],
                        )
                      : null,
                  color: active ? null : AppTheme.touchFeedback,
                  boxShadow: active
                      ? const [
                          BoxShadow(
                              color: Color(0x88FFD07A),
                              blurRadius: 14,
                              spreadRadius: 2),
                          BoxShadow(
                              color: Color(0x44FFB830),
                              blurRadius: 6,
                              spreadRadius: 0),
                        ]
                      : null,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // ─── Tap hint ─────────────────────────────────────────────────────────────
  Widget _buildTapHint() {
    return Positioned(
      left: 0, right: 0,
      bottom: 68,
      child: AnimatedBuilder(
        animation: Listenable.merge([_hintCtrl, _hintGlowCtrl]),
        builder: (_, __) {
          final pulse = _hintCtrl.value;
          final glow  = _hintGlowCtrl.value;
          return Opacity(
            opacity: 0.45 + 0.50 * pulse,
            child: Transform.scale(
              scale: 0.95 + 0.05 * pulse,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                        colors: [Color(0x22FFFFFF), Color(0x0DFFFFFF)],
                      ),
                      border: Border.all(
                          color: const Color(0x44FFD07A), width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Color.fromRGBO(
                              255, 208, 122, 0.15 + 0.20 * glow),
                          blurRadius: 18 + 8 * glow,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Tap to continue',
                          style: GoogleFonts.nunito(
                            fontSize: 13, fontWeight: FontWeight.w700,
                            color: Colors.white, letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text('✨', style: TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Completion overlay ───────────────────────────────────────────────────
  Widget _buildCompletion(Size size) {
    return AnimatedBuilder(
      animation: _completionCtrl,
      builder: (_, __) {
        final t = CurvedAnimation(
            parent: _completionCtrl, curve: Curves.easeOutCubic)
            .value;
        return Opacity(
          opacity: t,
          child: Transform.scale(
            scale: 0.88 + 0.12 * t,
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StaggeredStars(parentCtrl: _completionCtrl),
                      const SizedBox(height: 28),
                      Text(
                        'Great Job!',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 48,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.1,
                          letterSpacing: 0.8,
                          shadows: const [
                            Shadow(
                                color: Color(0xAAFFD07A),
                                blurRadius: 32,
                                offset: Offset(0, 5)),
                            Shadow(
                                color: Color(0x443B1ECE), blurRadius: 60),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'You helped bring the story to life!',
                        style: GoogleFonts.nunito(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.white80,
                          letterSpacing: 0.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Now draw your favorite part of the story!',
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.white60,
                          height: 1.55,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: size.height * 0.062),
                      _CompletionCta(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          SoundService.instance.play('StartActivites.wav');
                          widget.onFinished?.call();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STORYBOOK CARD  — now StatefulWidget so it owns its reveal animation
// ─────────────────────────────────────────────────────────────────────────────
class _StorybookCard extends StatefulWidget {
  final Size size;
  final StoryPageData page;
  final Animation<double> kbAnim;

  const _StorybookCard({
    super.key,
    required this.size,
    required this.page,
    required this.kbAnim,
  });

  @override
  State<_StorybookCard> createState() => _StorybookCardState();
}

class _StorybookCardState extends State<_StorybookCard>
    with SingleTickerProviderStateMixin {

  late final AnimationController _revealCtrl;
  late final Animation<double>   _imgReveal;
  late final Animation<double>   _textReveal;

  @override
  void initState() {
    super.initState();
    // Every new card starts its reveal independently — staggered cinematic entry
    _revealCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 980));
    _imgReveal = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _revealCtrl,
            curve: const Interval(0.0, 0.58, curve: Curves.easeOutCubic)));
    _textReveal = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _revealCtrl,
            curve: const Interval(0.44, 1.0, curve: Curves.easeOut)));
    _revealCtrl.forward();
  }

  @override
  void dispose() {
    _revealCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            color: const Color(0x28FFFFFF),
            border:
                Border.all(color: const Color(0x44FFFFFF), width: 1.2),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 52,
                  offset: Offset(0, 18)),
              BoxShadow(
                  color: Color(0x16FFD07A),
                  blurRadius: 70,
                  spreadRadius: 10),
            ],
          ),
          child: Stack(
            children: [
              // Image fills top 62%
              Positioned.fill(
                child: Column(
                  children: [
                    Expanded(
                      flex: 62,
                      child: _IllustrationArea(
                        page: widget.page,
                        reveal: _imgReveal,
                        kbAnim: widget.kbAnim,
                      ),
                    ),
                    const Expanded(flex: 38, child: SizedBox()),
                  ],
                ),
              ),

              // Deep gradient bridge — image fades into text area
              Positioned(
                left: 0, right: 0,
                top: size.height * 0.25,
                height: size.height * 0.25,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.45, 1.0],
                      colors: [
                        Color(0x00000000),
                        Color(0x990A0620),
                        Color(0xCC0A0620),
                      ],
                    ),
                  ),
                ),
              ),

              // Text area — bottom 38%
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: _TextArea(
                    page: widget.page, reveal: _textReveal),
              ),

              // Subtle vignette
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const RadialGradient(
                      center: Alignment.center,
                      radius: 1.1,
                      colors: [
                        Color(0x00000000),
                        Color(0x22000000),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ILLUSTRATION AREA — ken-burns + parallax + reveal fade
// ─────────────────────────────────────────────────────────────────────────────
class _IllustrationArea extends StatelessWidget {
  final StoryPageData page;
  final Animation<double> reveal;
  final Animation<double> kbAnim;

  const _IllustrationArea({
    required this.page,
    required this.reveal,
    required this.kbAnim,
  });

  @override
  Widget build(BuildContext context) {
    final imgPath = page.assetImage ?? 'assets/images/area_image.webp';
    return AnimatedBuilder(
      animation: Listenable.merge([reveal, kbAnim]),
      builder: (_, __) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Ken-Burns: slow scale + subtle vertical parallax
            Transform.scale(
              scale: kbAnim.value,
              child: Transform.translate(
                offset: Offset(0, -6 * (kbAnim.value - 1.0) / 0.055),
                child: Image.asset(
                  imgPath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF1A3060),
                          Color(0xFF3A2280),
                          Color(0xFF6040B0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Top vignette
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment(0, 0.45),
                  colors: [Color(0x88000000), Color(0x00000000)],
                ),
              ),
            ),

            // Small accent flare
            const Positioned(
              top: -24, left: -24,
              child: _OrbSmall(d: 140, color: Color(0x18FFFFFF)),
            ),

            // Reveal: opacity wipe — image materialises from darkness
            Positioned.fill(
              child: Opacity(
                opacity: (1.0 - reveal.value).clamp(0.0, 1.0),
                child: const ColoredBox(color: AppTheme.bgDeepest),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TEXT AREA — warm gradient bg, staggered fade-up entry
// ─────────────────────────────────────────────────────────────────────────────
class _TextArea extends StatelessWidget {
  final StoryPageData page;
  final Animation<double> reveal;

  const _TextArea({required this.page, required this.reveal});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: reveal,
      builder: (_, __) => Opacity(
        opacity: reveal.value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - reveal.value)),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x000A0620),
                  Color(0x771A0E3A),
                  Color(0xBB1A0E3A),
                ],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 32),
            child: Center(child: _buildRichText()),
          ),
        ),
      ),
    );
  }

  Widget _buildRichText() {
    final text     = page.text;
    final emphasis = page.emphasisWord;

    if (emphasis == null || !text.contains(emphasis)) {
      return _plain(text);
    }

    final idx    = text.indexOf(emphasis);
    final before = text.substring(0, idx);
    final after  = text.substring(idx + emphasis.length);

    return Text.rich(
      TextSpan(
        style: _bodyStyle(),
        children: [
          TextSpan(text: before),
          TextSpan(
            text: emphasis,
            style: GoogleFonts.playfairDisplay(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: AppTheme.accentAmber,
              height: 1.78,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _plain(String t) =>
      Text(t, style: _bodyStyle(), textAlign: TextAlign.center);

  TextStyle _bodyStyle() => GoogleFonts.playfairDisplay(
        fontSize: 21,
        fontWeight: FontWeight.w500,
        color: const Color(0xFFFFF8EC), // warm paper-white
        height: 1.78,
        letterSpacing: 0.14,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// STAGGERED STARS
// ─────────────────────────────────────────────────────────────────────────────
class _StaggeredStars extends StatefulWidget {
  final AnimationController parentCtrl;
  const _StaggeredStars({required this.parentCtrl});

  @override
  State<_StaggeredStars> createState() => _StaggeredStarsState();
}

class _StaggeredStarsState extends State<_StaggeredStars>
    with TickerProviderStateMixin {
  final List<AnimationController> _ctrls  = [];
  final List<Animation<double>>   _scales = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 3; i++) {
      final ctrl = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 550));
      final scale = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(parent: ctrl, curve: Curves.elasticOut));
      _ctrls.add(ctrl);
      _scales.add(scale);
      Future.delayed(Duration(milliseconds: 180 + i * 220), () {
        if (mounted) ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _scales[i],
          builder: (_, __) => Transform.scale(
            scale: _scales[i].value,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '⭐',
                style: TextStyle(fontSize: 34 + i * 4.0),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CTA BUTTON — gradient, gold glow, shimmer, press scale
// ─────────────────────────────────────────────────────────────────────────────
class _CompletionCta extends StatefulWidget {
  final VoidCallback onTap;
  const _CompletionCta({required this.onTap});

  @override
  State<_CompletionCta> createState() => _CompletionCtaState();
}

class _CompletionCtaState extends State<_CompletionCta>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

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
        scale: _pressed ? 0.93 : 1.0,
        duration: _pressed
            ? const Duration(milliseconds: 70)
            : const Duration(milliseconds: 400),
        curve: _pressed ? Curves.easeIn : Curves.elasticOut,
        child: AnimatedBuilder(
          animation: _shimmer,
          builder: (_, __) {
            final sx = -1.1 + 2.3 * _shimmer.value;
            return SizedBox(
              height: 77.0,
              child: Stack(
                children: [
                  Positioned(
                    bottom: 0, left: 0, right: 0, height: 70,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(38),
                        color: const Color(0xFF7A3D00),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x55FFB84D),
                              blurRadius: 36,
                              spreadRadius: 2,
                              offset: Offset(0, 8)),
                          BoxShadow(
                              color: Color(0x303030AA),
                              blurRadius: 20,
                              spreadRadius: 0,
                              offset: Offset(0, 16)),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0, left: 0, right: 0, height: 70,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(38),
                      child: Stack(
                        children: [
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(-0.5, -1),
                                end: Alignment(0.5, 1),
                                stops: [0.0, 0.45, 1.0],
                                colors: [
                                  AppTheme.ctaGold,
                                  AppTheme.ctaAmber,
                                  AppTheme.ctaBurnt,
                                ],
                              ),
                            ),
                            child: SizedBox.expand(),
                          ),
                          const Positioned(
                            bottom: 0, left: 0, right: 0, height: 20,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x00000000),
                                    Color(0x28000000),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Positioned(
                            top: 7, left: 24, width: 110, height: 10,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(10)),
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xAAFFFFFF),
                                    Color(0x00FFFFFF),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: FractionalTranslation(
                              translation: Offset(sx, 0),
                              child: FractionallySizedBox(
                                widthFactor: 0.25,
                                alignment: Alignment.centerLeft,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Color(0x00FFFFFF),
                                      Color(0x3DFFFFFF),
                                      Color(0x00FFFFFF),
                                    ]),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🎨',
                                    style: TextStyle(fontSize: 28)),
                                const SizedBox(width: 12),
                                Text(
                                  'Start Drawing',
                                  style: GoogleFonts.nunito(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF3A1800),
                                    letterSpacing: 0.4,
                                    shadows: const [
                                      Shadow(
                                          color: Color(0x40FFFFFF),
                                          blurRadius: 6,
                                          offset: Offset(0, 1)),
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
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────────────────────
class _Orb extends StatelessWidget {
  final double d;
  final Color color;
  const _Orb({required this.d, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: d,
        height: d,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, Colors.transparent]),
          ),
        ),
      );
}

class _OrbSmall extends StatelessWidget {
  final double d;
  final Color color;
  const _OrbSmall({required this.d, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: d,
        height: d,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, Colors.transparent]),
          ),
        ),
      );
}

// Sparkle particles
class _SparklePainter extends CustomPainter {
  final double phase;
  _SparklePainter(this.phase);

  static final _rng = math.Random(7);
  static final _pts = List.generate(34, (i) {
    final r = _rng;
    return (
      x: r.nextDouble(),
      y: r.nextDouble(),
      size: 0.7 + r.nextDouble() * 2.4,
      speed: 0.14 + r.nextDouble() * 0.52,
      phase0: r.nextDouble(),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _pts) {
      final t       = ((phase * p.speed + p.phase0) % 1.0);
      final opacity = math.sin(t * math.pi).clamp(0.0, 1.0) * 0.65;
      if (opacity < 0.02) continue;
      canvas.drawCircle(
        Offset(p.x * size.width, p.y * size.height),
        p.size,
        Paint()
          ..color = Color.fromRGBO(255, 218, 130, opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.phase != phase;
}
