import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/story_shared_widgets.dart';
import '../../draw/presentation/screens/drawing_task_screen.dart';

class StoryCompletionScreen extends StatefulWidget {
  final Map<String, dynamic> worldState;
  final String storyTitle;
  final String? sessionId;

  const StoryCompletionScreen({
    super.key,
    required this.worldState,
    this.storyTitle = 'Your Story',
    this.sessionId,
  });

  @override
  State<StoryCompletionScreen> createState() => _StoryCompletionScreenState();
}

class _StoryCompletionScreenState extends State<StoryCompletionScreen>
    with TickerProviderStateMixin {
  late AnimationController _ctrl;
  late AnimationController _ctaPulse;

  late Animation<double> _starScale;
  late Animation<double> _titleFade;
  late Animation<double> _card1Fade;
  late Animation<double> _card2Fade;
  late Animation<double> _card3Fade;
  late Animation<double> _ctaFade;
  late Animation<double> _ctaPulseScale;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();

    _starScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.12, 0.40, curve: Curves.elasticOut),
      ),
    );
    _titleFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.28, 0.55, curve: Curves.easeOut),
    );
    _card1Fade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.40, 0.65, curve: Curves.easeOut),
    );
    _card2Fade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.52, 0.77, curve: Curves.easeOut),
    );
    _card3Fade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.62, 0.87, curve: Curves.easeOut),
    );
    _ctaFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
    );

    _ctaPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _ctaPulseScale = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _ctaPulse, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _ctaPulse.dispose();
    super.dispose();
  }

  Widget _animateIn(Animation<double> anim, Widget child) {
    return AnimatedBuilder(
      animation: anim,
      builder: (_, ch) => Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - anim.value) * 20),
          child: ch,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final moralLessons = List<String>.from(widget.worldState['moral_lessons'] ?? []);
    final childChoices = List<String>.from(widget.worldState['child_choices'] ?? []);
    final theme = widget.worldState['theme'] as String? ?? '';
    final plotSoFar = widget.worldState['plot_so_far'] as String? ?? '';

    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: StoryBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StoryStarField(count: 22),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Star ────────────────────────────────────────────────
                    ScaleTransition(
                      scale: _starScale,
                      child: const Text(
                        '🌟',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 76),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── "The End!" gold shimmer ─────────────────────────────
                    _animateIn(
                      _titleFade,
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: AppTheme.ctaGradientColors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: Text(
                          'The End!',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    _animateIn(
                      _titleFade,
                      Text(
                        widget.storyTitle,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.white80,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    _animateIn(
                      _titleFade,
                      Text(
                        'You helped guide the story'
                        '${theme.isNotEmpty ? ' in a $theme world' : ''}.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppTheme.white60,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── Story recap ─────────────────────────────────────────
                    if (plotSoFar.isNotEmpty) ...[
                      _animateIn(
                        _card1Fade,
                        _RecapCard(text: plotSoFar, storyTitle: widget.storyTitle),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // ── Moral lessons ───────────────────────────────────────
                    if (moralLessons.isNotEmpty) ...[
                      _animateIn(
                        _card2Fade,
                        _SectionCard(
                          icon: '💡',
                          title: 'What the story taught',
                          children: moralLessons
                              .map((lesson) => _BulletRow(text: lesson))
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // ── Child's choices ─────────────────────────────────────
                    if (childChoices.isNotEmpty) ...[
                      _animateIn(
                        _card3Fade,
                        _SectionCard(
                          icon: '🗺️',
                          title: 'The choices you made',
                          children: childChoices
                              .map(
                                (choice) => _BulletRow(
                                  text: choice,
                                  bulletColor: AppTheme.ctaGold,
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],

                    // ── CTA ─────────────────────────────────────────────────
                    _animateIn(
                      _ctaFade,
                      ScaleTransition(
                        scale: _ctaPulseScale,
                        child: StoryGoldButton(
                          label: 'Next Activity 🚀',
                          fullWidth: true,
                          fontSize: 20,
                          onTap: () {
                            if (widget.sessionId != null) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => DrawingTaskScreen(
                                    sessionId: widget.sessionId!,
                                    worldState: widget.worldState,
                                  ),
                                ),
                              );
                            } else {
                              Navigator.pop(context, true);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Story recap card (warm cream glass + quote mark) ──────────────────────────

class _RecapCard extends StatelessWidget {
  final String text;
  final String storyTitle;
  const _RecapCard({required this.text, required this.storyTitle});

  @override
  Widget build(BuildContext context) {
    return StoryGlassCard(
      backgroundColor: AppTheme.storyCardWarm,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📖', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Text(
                'Your story',
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Decorative open-quote
          Text(
            '"',
            style: GoogleFonts.lora(
              fontSize: 56,
              color: AppTheme.ctaGold,
              height: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(text, style: AppTheme.storyBodyItalic),
        ],
      ),
    );
  }
}

// ── Section card ───────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String icon;
  final String title;
  final List<Widget> children;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return StoryGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

// ── Bullet row ─────────────────────────────────────────────────────────────────

class _BulletRow extends StatelessWidget {
  final String text;
  final Color bulletColor;

  const _BulletRow({
    required this.text,
    this.bulletColor = AppTheme.bgViolet,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: bulletColor,
                boxShadow: [
                  BoxShadow(
                    color: bulletColor.withValues(alpha: 0.6),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 15,
                color: AppTheme.white80,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
