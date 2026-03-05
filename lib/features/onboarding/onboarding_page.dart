import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../../core/theme/app_theme.dart';
import '../../core/services/onboarding_service.dart';
import '../home/home_screen.dart';

/// Animated onboarding page with playful game-like interactions
/// First screen shown when launching the app
/// Features engaging animations designed for kids
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> with TickerProviderStateMixin {
  int _currentPage = 0;
  final int _totalPages = 3;
  bool _isSkipPressed = false;
  bool _isNextPressed = false;
  final OnboardingService _onboardingService = OnboardingService();

  // Page controller for swipe gestures
  late PageController _pageController;

  // Animation controllers
  late AnimationController _imageController;
  late AnimationController _textController;
  late AnimationController _floatingController;
  late AnimationController _particleController;

  // Animations
  late Animation<double> _imageScale;
  late Animation<double> _imageRotation;
  late Animation<double> _imageFade;
  late Animation<Offset> _imageSlide;
  late Animation<double> _titleFade;
  late Animation<Offset> _titleSlide;
  late Animation<double> _subtitleFade;
  late Animation<Offset> _subtitleSlide;
  late Animation<double> _float;

  @override
  void initState() {
    super.initState();

    // Initialize page controller
    _pageController = PageController(initialPage: 0);

    // Image entrance animation (800ms)
    _imageController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _imageScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _imageController,
        curve: Curves.elasticOut,
      ),
    );

    _imageRotation = Tween<double>(begin: -0.2, end: 0.0).animate(
      CurvedAnimation(
        parent: _imageController,
        curve: Curves.easeOutBack,
      ),
    );

    _imageFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _imageController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _imageSlide = Tween<Offset>(
      begin: const Offset(0, -0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _imageController,
        curve: Curves.easeOutCubic,
      ),
    );

    // Text animations (600ms, delayed)
    _textController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textController,
        curve: Curves.easeIn,
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: Curves.easeOutCubic,
      ),
    );

    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeIn),
      ),
    );

    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    // Continuous floating animation
    _floatingController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _float = Tween<double>(begin: -10, end: 10).animate(
      CurvedAnimation(
        parent: _floatingController,
        curve: Curves.easeInOut,
      ),
    );

    // Particle/sparkle animation
    _particleController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    )..repeat();

    // Start entrance animations with stagger
    _imageController.forward();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _textController.forward();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _imageController.dispose();
    _textController.dispose();
    _floatingController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    if (!mounted) return;

    setState(() {
      _currentPage = page;
    });

    // Small delay to ensure page transition completes before restarting animations
    Future.delayed(const Duration(milliseconds: 50), () {
      if (!mounted) return;

      // Replay animations when page changes
      _imageController.reset();
      _textController.reset();
      _imageController.forward();
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) _textController.forward();
      });
    });
  }

  void _handleSkip() async {
    HapticFeedback.lightImpact();
    await _onboardingService.markOnboardingComplete();
    
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const HomePage(),
      ),
    );
  }

  void _handleNext() async {
    HapticFeedback.mediumImpact();
    if (_currentPage < _totalPages - 1) {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      // Last page - mark complete and navigate
      await _onboardingService.markOnboardingComplete();
      
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => const HomePage(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Stack(
        children: [
          // Animated gradient background
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            width: double.infinity,
            height: double.infinity,
            decoration: AppTheme.gradientBackground,
          ),

          // Floating particles/sparkles
          _buildFloatingParticles(),

          // Main content with PageView for swipe gestures
          SafeArea(
            child: Column(
              children: [
                // PageView for swipeable pages
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    itemCount: _totalPages,
                    physics: const BouncingScrollPhysics(),
                    padEnds: false,
                    clipBehavior: Clip.hardEdge,
                    itemBuilder: (context, index) {
                      return Container(
                        width: double.infinity,
                        height: double.infinity,
                        clipBehavior: Clip.hardEdge,
                        decoration: const BoxDecoration(),
                        child: SingleChildScrollView(
                          physics: const NeverScrollableScrollPhysics(),
                          child: AnimatedBuilder(
                            key: ValueKey('page_$index'),
                            animation: Listenable.merge([_imageController, _textController, _floatingController]),
                            builder: (context, child) {
                              return ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: MediaQuery.of(context).size.height -
                                      MediaQuery.of(context).padding.top -
                                      MediaQuery.of(context).padding.bottom - 150,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(height: 20),

                                    // Animated books image
                                    Transform.translate(
                                      offset: Offset(0, _float.value),
                                      child: SlideTransition(
                                        position: _imageSlide,
                                        child: FadeTransition(
                                          opacity: _imageFade,
                                          child: Transform.scale(
                                            scale: _imageScale.value,
                                            child: Transform.rotate(
                                              angle: _imageRotation.value,
                                              child: Container(
                                                width: screenWidth * 0.7,
                                                height: screenWidth * 0.65,
                                                padding: const EdgeInsets.all(16),
                                                child: Image.asset(
                                                  _getImagePath(),
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (context, error, stackTrace) {
                                                    return Center(
                                                      child: Icon(
                                                        Icons.menu_book_rounded,
                                                        size: 100,
                                                        color: AppTheme.navigationActive.withValues(alpha: 0.5),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 64),

                                    // Animated title and description
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 40),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Animated Title
                                          SlideTransition(
                                            position: _titleSlide,
                                            child: FadeTransition(
                                              opacity: _titleFade,
                                              child: Text(
                                                _getTitle(),
                                                textAlign: TextAlign.center,
                                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                                  color: AppTheme.textHighEmphasis,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.2,
                                                ),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 16),

                                          // Animated Subtitle
                                          SlideTransition(
                                            position: _subtitleSlide,
                                            child: FadeTransition(
                                              opacity: _subtitleFade,
                                              child: Text(
                                                _getSubtitle(),
                                                textAlign: TextAlign.center,
                                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                  color: AppTheme.textMediumEmphasis,
                                                  height: 1.5,
                                                  letterSpacing: 0.25,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Bottom navigation area
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.touchTargetSpacing,
                    vertical: AppTheme.touchTargetSpacing,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated progress dots
                      _buildProgressDots(),

                      const SizedBox(height: 24),

                      // Navigation controls
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Skip button
                          _buildSkipButton(),

                          // Next/Arrow button
                          _buildNextButton(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Get title based on current page
  String _getTitle() {
    switch (_currentPage) {
      case 0:
        return 'Create Your Stories';
      case 1:
        return 'Create Your Art';
      case 2:
        return 'Move Your Body';
      default:
        return 'Create Your Stories';
    }
  }

  /// Get subtitle based on current page
  String _getSubtitle() {
    switch (_currentPage) {
      case 0:
        return 'New magical stories made just for you';
      case 1:
        return 'Turn your drawings into magical pictures';
      case 2:
        return 'Fun challenges to jump, stretch, and play';
      default:
        return 'New magical stories made just for you';
    }
  }

  /// Get image path based on current page
  String _getImagePath() {
    switch (_currentPage) {
      case 0:
        return 'lib/assets/books.png';
      case 1:
        return 'lib/assets/draw.png';
      case 2:
        return 'lib/assets/sport.png';
      default:
        return 'lib/assets/books.png';
    }
  }

  /// Builds floating particles decoration
  Widget _buildFloatingParticles() {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        return Stack(
          children: List.generate(8, (index) {
            final offset = _particleController.value * 2 * math.pi + (index * math.pi / 4);
            final size = 4.0 + (index % 3) * 2;
            return Positioned(
              left: 50 + index * 40 + math.sin(offset) * 20,
              top: 100 + index * 60 + math.cos(offset) * 30,
              child: Opacity(
                opacity: (math.sin(offset) + 1) / 4,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: AppTheme.navigationActive.withValues(alpha: 0.3),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.navigationActive.withValues(alpha: 0.2),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  /// Builds animated progress dots indicator
  Widget _buildProgressDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        _totalPages,
        (index) {
          final isActive = index == _currentPage;
          final isPassed = index < _currentPage;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutBack,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive
                  ? AppTheme.navigationActive
                  : isPassed
                      ? AppTheme.navigationActive.withValues(alpha: 0.6)
                      : AppTheme.navigationInactive,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        },
      ),
    );
  }

  /// Builds skip button with bouncy animation
  Widget _buildSkipButton() {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isSkipPressed = true),
      onTapUp: (_) {
        setState(() => _isSkipPressed = false);
        _handleSkip();
      },
      onTapCancel: () => setState(() => _isSkipPressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150),
        scale: _isSkipPressed ? 0.9 : 1.0,
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: AppTheme.feedbackDuration,
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: _isSkipPressed
                ? AppTheme.touchFeedback
                : AppTheme.touchFeedback.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            border: Border.all(
              color: AppTheme.navigationActive.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Text(
            'Skip',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppTheme.navigationActive,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }

  /// Builds next/arrow button with playful animation
  Widget _buildNextButton() {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isNextPressed = true),
      onTapUp: (_) {
        setState(() => _isNextPressed = false);
        _handleNext();
      },
      onTapCancel: () => setState(() => _isNextPressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150),
        scale: _isNextPressed ? 0.85 : 1.0,
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: _isNextPressed
                ? AppTheme.navigationActive.withValues(alpha: 0.9)
                : AppTheme.navigationActive.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.navigationActive,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.navigationActive.withValues(alpha: 0.3),
                blurRadius: _isNextPressed ? 0 : 12,
                spreadRadius: _isNextPressed ? 0 : 2,
                offset: Offset(0, _isNextPressed ? 0 : 4),
              ),
            ],
          ),
          child: AnimatedRotation(
            duration: const Duration(milliseconds: 300),
            turns: _isNextPressed ? 0.1 : 0.0,
            child: Icon(
              _currentPage == _totalPages - 1 ? Icons.check_rounded : Icons.arrow_forward_rounded,
              color: AppTheme.navigationActive,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}
