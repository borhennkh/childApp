import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────────────────────────────────────────────
class StoryPageData {
  /// assetImage: override per-page illustration; null → default area_image.webp
  final String? assetImage;
  final String text;
  final String? emphasisWord;

  const StoryPageData({
    this.assetImage,
    required this.text,
    this.emphasisWord,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// PALETTE
// ─────────────────────────────────────────────────────────────────────────────
class _C {
  static const Color bgDeep  = Color(0xFF08061E);
  static const Color gold    = Color(0xFFFFD07A);
  static const Color paper   = Color(0xFFFFF8EC);
  static const Color white80 = Color(0xCCFFFFFF);
  static const Color white60 = Color(0x99FFFFFF);
  static const Color white20 = Color(0x33FFFFFF);
  static const Color white08 = Color(0x14FFFFFF);
}

// ─────────────────────────────────────────────────────────────────────────────
// SAMPLE STORY (replace with AI content at runtime)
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

  int  _currentPage   = 0;
  bool _showCompletion = false;
  bool get _isLastPage => _currentPage >= widget.pages.length - 1;

  // Continuous ambient
  late final AnimationController _bgCtrl;
  late final AnimationController _sparkleCtrl;

  // Per-page reveal
  late AnimationController _pageCtrl;
  late Animation<double>   _imgReveal;
  late Animation<double>   _textReveal;

  // Completion
  late final AnimationController _completionCtrl;

  // Tap hint (shown until first advance)
  late final AnimationController _hintCtrl;
  bool _hintDismissed = false;

  late final Animation<double> _bgFloat;
  late final Animation<double> _sparkle;

  void _initPageCtrl() {
    _pageCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 950));
    _imgReveal = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _pageCtrl,
            curve: const Interval(0.0, 0.58, curve: Curves.easeOutCubic)));
    _textReveal = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _pageCtrl,
            curve: const Interval(0.44, 1.0, curve: Curves.easeOut)));
  }

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 9))
      ..repeat(reverse: true);
    _bgFloat = CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut);

    _sparkleCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 5))
      ..repeat();
    _sparkle = CurvedAnimation(parent: _sparkleCtrl, curve: Curves.linear);

    _completionCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

    _hintCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);

    _initPageCtrl();
    _pageCtrl.forward();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _bgCtrl.dispose();
    _sparkleCtrl.dispose();
    _pageCtrl.dispose();
    _completionCtrl.dispose();
    _hintCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_showCompletion) { return; }
    HapticFeedback.lightImpact();
    if (!_hintDismissed) { setState(() => _hintDismissed = true); }

    if (_isLastPage) {
      setState(() => _showCompletion = true);
      _completionCtrl.forward();
    } else {
      _pageCtrl.dispose();
      _initPageCtrl();
      setState(() => _currentPage++);
      _pageCtrl.forward();
    }
  }

  // ── BUILD ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _C.bgDeep,
      body: GestureDetector(
        onTap: _handleTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          children: [
            // 1. Layered background
            _buildBackground(),
            // 2. Drifting orbs
            _buildOrbs(size),
            // 3. Sparkle particles
            AnimatedBuilder(
              animation: _sparkle,
              builder: (_, __) => CustomPaint(
                size: size,
                painter: _SparklePainter(_sparkle.value),
              ),
            ),
            // 4. Content
            if (!_showCompletion) _buildContent(size),
            if (_showCompletion)  _buildCompletion(size),
            // 5. Chrome (on top)
            if (!_showCompletion) _buildTopBar(),
            if (!_showCompletion) _buildProgressDots(size),
            if (!_showCompletion && !_hintDismissed) _buildTapHint(size),
          ],
        ),
      ),
    );
  }

  // ── Background ─────────────────────────────────────────────────────────────
  Widget _buildBackground() {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.30, 0.65, 1.0],
            colors: [
              Color(0xFF1A0E4A), // warm indigo top
              Color(0xFF0F0930), // deep navy
              Color(0xFF08061E), // near-black
              Color(0xFF020110), // edge
            ],
          ),
        ),
      ),
    );
  }

  // ── Drifting orbs ─────────────────────────────────────────────────────────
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
            // Extra small accent orbs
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

  // ── Top bar ───────────────────────────────────────────────────────────────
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
                    color: _C.white08,
                    border: Border.all(color: _C.white20, width: 1),
                    boxShadow: const [BoxShadow(color: Color(0x25000000), blurRadius: 8)],
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _C.white80),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.storyTitle,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 15, fontWeight: FontWeight.w600,
                    color: _C.white60, letterSpacing: 0.4,
                  ),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: _C.white08,
                  border: Border.all(color: _C.white20, width: 1),
                ),
                child: Text(
                  '${_currentPage + 1} / ${widget.pages.length}',
                  style: GoogleFonts.nunito(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: _C.white60, letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Main story content (with AnimatedSwitcher for page transitions) ─────
  Widget _buildContent(Size size) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          top: size.height * 0.092,
          bottom: size.height * 0.092,
          left: 18,
          right: 18,
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            transitionBuilder: (child, anim) {
              return FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.05, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                  child: child,
                ),
              );
            },
            child: _StorybookCard(
              key: ValueKey(_currentPage),
              size: size,
              page: widget.pages[_currentPage],
              imgReveal: _imgReveal,
              textReveal: _textReveal,
            ),
          ),
        ),
      ),
    );
  }

  // ── Progress dots ─────────────────────────────────────────────────────────
  Widget _buildProgressDots(Size size) {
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
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 26 : 7,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: active ? _C.gold : const Color(0x35FFFFFF),
                  boxShadow: active
                      ? const [BoxShadow(color: Color(0x66FFD07A), blurRadius: 10, spreadRadius: 1)]
                      : null,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // ── Tap hint ──────────────────────────────────────────────────────────────
  Widget _buildTapHint(Size size) {
    return Positioned(
      left: 0, right: 0,
      bottom: 68, // sits above the progress dots, never overlaps the card text
      child: AnimatedBuilder(
        animation: _hintCtrl,
        builder: (_, __) => Opacity(
          opacity: 0.40 + 0.50 * _hintCtrl.value,
          child: Transform.scale(
            scale: 0.96 + 0.04 * _hintCtrl.value,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    color: _C.white08,
                    border: Border.all(color: _C.white20, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Tap to continue',
                        style: GoogleFonts.nunito(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: Colors.white, letterSpacing: 0.3,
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
        ),
      ),
    );
  }

  // ── Completion overlay ─────────────────────────────────────────────────────
  Widget _buildCompletion(Size size) {
    return AnimatedBuilder(
      animation: _completionCtrl,
      builder: (_, __) {
        final t = CurvedAnimation(parent: _completionCtrl, curve: Curves.easeOutCubic).value;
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
                      // Staggered star row
                      _StaggeredStars(parentCtrl: _completionCtrl),
                      const SizedBox(height: 28),

                      // Headline
                      Text(
                        'Great Job!',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 48, fontWeight: FontWeight.w700,
                          color: Colors.white, height: 1.1, letterSpacing: 0.8,
                          shadows: const [
                            Shadow(color: Color(0xAAFFD07A), blurRadius: 32, offset: Offset(0, 5)),
                            Shadow(color: Color(0x443B1ECE), blurRadius: 60),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),

                      // Updated subtitle
                      Text(
                        'You helped bring the story to life!',
                        style: GoogleFonts.nunito(
                          fontSize: 18, fontWeight: FontWeight.w700,
                          color: _C.white80, letterSpacing: 0.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),

                      // Drawing connection
                      Text(
                        'Now draw your favorite part of the story!',
                        style: GoogleFonts.nunito(
                          fontSize: 15, fontWeight: FontWeight.w500,
                          color: _C.white60, height: 1.55,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      SizedBox(height: size.height * 0.062),

                      // CTA
                      _CompletionCta(
                        onTap: () {
                          HapticFeedback.mediumImpact();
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
// STORYBOOK CARD — merged image + text as one continuous surface
// ─────────────────────────────────────────────────────────────────────────────
class _StorybookCard extends StatelessWidget {
  final Size size;
  final StoryPageData page;
  final Animation<double> imgReveal;
  final Animation<double> textReveal;

  const _StorybookCard({
    super.key,
    required this.size,
    required this.page,
    required this.imgReveal,
    required this.textReveal,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            color: const Color(0x10FFFFFF),
            border: Border.all(color: const Color(0x30FFFFFF), width: 1.2),
            boxShadow: const [
              BoxShadow(color: Color(0x55000000), blurRadius: 52, offset: Offset(0, 18)),
              BoxShadow(color: Color(0x16FFD07A), blurRadius: 70, spreadRadius: 10),
            ],
          ),
          // Use Stack to merge image and text — no hard divider
          child: Stack(
            children: [
              // ── Image fills top 60% ───────────────────────────────────
              Positioned.fill(
                child: Column(
                  children: [
                    Expanded(flex: 62, child: _IllustrationArea(page: page, reveal: imgReveal)),
                    const Expanded(flex: 38, child: SizedBox()),
                  ],
                ),
              ),

              // ── Deep gradient bridge (image → text area) ───────────────
              Positioned(
                left: 0, right: 0,
                // starts at ~45% height, bleeds through to ~75%
                top: size.height * 0.28,
                height: size.height * 0.22,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.55, 1.0],
                      colors: [
                        Color(0x00000000),
                        Color(0xCC0A0620),
                        Color(0xFF0A0620),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Text area fills bottom 38% ─────────────────────────────
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: _TextArea(page: page, reveal: textReveal),
              ),

              // ── Subtle vignette corners ────────────────────────────────
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const RadialGradient(
                      center: Alignment.center,
                      radius: 1.1,
                      colors: [Color(0x00000000), Color(0x22000000)],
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
// ILLUSTRATION AREA
// ─────────────────────────────────────────────────────────────────────────────
class _IllustrationArea extends StatelessWidget {
  final StoryPageData page;
  final Animation<double> reveal;

  const _IllustrationArea({required this.page, required this.reveal});

  @override
  Widget build(BuildContext context) {
    final imgPath = page.assetImage ?? 'assets/images/area_image.webp';

    return AnimatedBuilder(
      animation: reveal,
      builder: (_, __) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Slight zoom scale (>1.0) for cinematic feel
            Transform.scale(
              scale: 1.04,
              child: Image.asset(
                imgPath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1A3060), Color(0xFF3A2280), Color(0xFF6040B0)],
                    ),
                  ),
                ),
              ),
            ),

            // Top vignette (blends with app chrome)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment(0, 0.45),
                  colors: [Color(0x88000000), Color(0x00000000)],
                ),
              ),
            ),

            // Inner top-left light flare
            const Positioned(
              top: -24, left: -24,
              child: _OrbSmall(d: 140, color: Color(0x18FFFFFF)),
            ),

            // Reveal wipe — starts covering image, slides UP as reveal increases
            Positioned.fill(
              child: Align(
                alignment: Alignment.topCenter,
                child: FractionalTranslation(
                  translation: Offset(0, -(reveal.value)),
                  child: const SizedBox.expand(
                    child: ColoredBox(color: Color(0xFF08061E)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TEXT AREA (overlaps the bridge gradient)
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
          offset: Offset(0, 10 * (1 - reveal.value)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 30),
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
              fontSize: 21, fontWeight: FontWeight.w700,
              color: _C.gold, height: 1.72,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _plain(String t) => Text(t, style: _bodyStyle(), textAlign: TextAlign.center);

  TextStyle _bodyStyle() => GoogleFonts.playfairDisplay(
    fontSize: 21, fontWeight: FontWeight.w500,
    color: _C.paper, height: 1.72, letterSpacing: 0.12,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// STAGGERED STARS for completion screen
// ─────────────────────────────────────────────────────────────────────────────
class _StaggeredStars extends StatefulWidget {
  final AnimationController parentCtrl;
  const _StaggeredStars({required this.parentCtrl});

  @override
  State<_StaggeredStars> createState() => _StaggeredStarsState();
}

class _StaggeredStarsState extends State<_StaggeredStars>
    with TickerProviderStateMixin {
  final List<AnimationController> _ctrls = [];
  final List<Animation<double>>   _scales = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 3; i++) {
      final ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
      final scale = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(parent: ctrl, curve: Curves.elasticOut));
      _ctrls.add(ctrl);
      _scales.add(scale);
      Future.delayed(Duration(milliseconds: 200 + i * 200), () {
        if (mounted) { ctrl.forward(); }
      });
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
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
              child: Text('⭐', style: TextStyle(fontSize: 34 + i * 4.0)),
            ),
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// COMPLETION CTA BUTTON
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
    _shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat();
  }

  @override
  void dispose() { _shimmer.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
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
                  // Depth shadow layer
                  Positioned(
                    bottom: 0, left: 0, right: 0, height: 70,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(38),
                        color: const Color(0xFF152A5E),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x555878FF),
                            blurRadius: 36, spreadRadius: 4, offset: Offset(0, 10),
                          ),
                          BoxShadow(
                            color: Color(0x203020BB),
                            blurRadius: 22, offset: Offset(0, 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Face layer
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
                                colors: [Color(0xFF8EA8FF), Color(0xFF5B7BFF), Color(0xFF3449D8)],
                              ),
                            ),
                            child: SizedBox.expand(),
                          ),
                          // Bottom dim
                          const Positioned(
                            bottom: 0, left: 0, right: 0, height: 20,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x00000000), Color(0x28000000)],
                                ),
                              ),
                            ),
                          ),
                          // Top gleam
                          const Positioned(
                            top: 7, left: 24, width: 110, height: 10,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.all(Radius.circular(10)),
                                gradient: LinearGradient(
                                  colors: [Color(0xAAFFFFFF), Color(0x00FFFFFF)],
                                ),
                              ),
                            ),
                          ),
                          // Shimmer sweep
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
                          // Label
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🎨', style: TextStyle(fontSize: 28)),
                                const SizedBox(width: 12),
                                Text(
                                  'Start Drawing',
                                  style: GoogleFonts.nunito(
                                    fontSize: 22, fontWeight: FontWeight.w900,
                                    color: Colors.white, letterSpacing: 0.4,
                                    shadows: const [Shadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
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
    width: d, height: d,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    ),
  );
}

// Const-friendly small orb used inside Positioned
class _OrbSmall extends StatelessWidget {
  final double d;
  final Color color;
  const _OrbSmall({required this.d, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: d, height: d,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    ),
  );
}

// Sparkle painter (unchanged, just more particles)
class _SparklePainter extends CustomPainter {
  final double phase;
  _SparklePainter(this.phase);

  static final _rng = math.Random(7);
  static final _pts = List.generate(30, (i) {
    final r = _rng;
    return (
      x: r.nextDouble(), y: r.nextDouble(),
      size: 0.7 + r.nextDouble() * 2.4,
      speed: 0.14 + r.nextDouble() * 0.52,
      phase0: r.nextDouble(),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _pts) {
      final t       = ((phase * p.speed + p.phase0) % 1.0);
      final opacity = math.sin(t * math.pi).clamp(0.0, 1.0) * 0.60;
      if (opacity < 0.02) { continue; }
      canvas.drawCircle(
        Offset(p.x * size.width, p.y * size.height),
        p.size,
        Paint()
          ..color = Color.fromRGBO(255, 218, 130, opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.phase != phase;
}
