import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/daily_progress_service.dart';
import '../../../../core/services/story_ai_service.dart';
import '../../bonding/data/activity_reward.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/story_shared_widgets.dart';
import 'story_completion_screen.dart';

class BeatScreen extends StatefulWidget {
  final String sessionId;
  final Map<String, dynamic> initialBeat;
  final String storyTitle;

  const BeatScreen({
    super.key,
    required this.sessionId,
    required this.initialBeat,
    this.storyTitle = 'Your Story',
  });

  @override
  State<BeatScreen> createState() => _BeatScreenState();
}

class _BeatScreenState extends State<BeatScreen>
    with SingleTickerProviderStateMixin {
  final StoryAiService _service = StoryAiService();

  late Map<String, dynamic> _beat;
  bool _isSubmitting = false;
  double _choiceFlashOpacity = 0.0;

  // ── Fade animation ─────────────────────────────────────────────────────────
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // ── Scene image (decoded off-thread) ──────────────────────────────────────
  Uint8List? _imageBytes;

  // ── Typewriter state ───────────────────────────────────────────────────────
  List<String> _words = [];
  int _revealedWordCount = 0;
  bool _textFullyRevealed = false;
  Timer? _typewriterTimer;

  bool _choicesVisible = false;

  static const _wordIntervalMs = 60;

  @override
  void initState() {
    super.initState();
    _beat = widget.initialBeat;

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);

    // Image and text start together — no waiting for each other.
    _decodeImageAsync(_beat);
    _fadeCtrl.forward();
    _startTypewriter(_beat['narrative_text'] as String? ?? '');
  }

  @override
  void dispose() {
    _typewriterTimer?.cancel();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ── Image decode (off main thread) ────────────────────────────────────────

  Future<void> _decodeImageAsync(Map<String, dynamic> beat) async {
    final b64 = beat['scene_image_b64'] as String?;
    if (b64 == null || b64.isEmpty) return;
    try {
      final bytes = await compute(base64Decode, b64);
      if (mounted && _beat == beat) setState(() => _imageBytes = bytes);
    } catch (_) {}
  }

  // ── Typewriter helpers ─────────────────────────────────────────────────────

  void _startTypewriter(String text) {
    _typewriterTimer?.cancel();
    final words = text.trim().split(RegExp(r'\s+'));
    setState(() {
      _words = words;
      _revealedWordCount = 0;
      _textFullyRevealed = false;
      _choicesVisible = false;
    });

    _typewriterTimer = Timer.periodic(
      const Duration(milliseconds: _wordIntervalMs),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          _revealedWordCount++;
          if (_revealedWordCount >= _words.length) {
            _revealedWordCount = _words.length;
            _textFullyRevealed = true;
            timer.cancel();
          }
        });
        if (_textFullyRevealed) {
          Future.delayed(const Duration(milliseconds: 400), () {
            if (mounted) setState(() => _choicesVisible = true);
          });
        }
      },
    );
  }

  void _skipTypewriter() {
    if (_textFullyRevealed) return;
    _typewriterTimer?.cancel();
    setState(() {
      _revealedWordCount = _words.length;
      _textFullyRevealed = true;
    });
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _choicesVisible = true);
    });
  }

  String get _displayedText =>
      _words.take(_revealedWordCount).join(' ');

  // ── Choice handler ─────────────────────────────────────────────────────────

  Future<void> _onChoiceTapped(String choice, {int choiceIndex = 0}) async {
    if (_isSubmitting) return;

    setState(() {
      _choiceFlashOpacity = 0.22;
      _isSubmitting = true;
    });
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _choiceFlashOpacity = 0.0);
    });

    final result = await _service.submitChoice(
      widget.sessionId,
      _beat['beat_number'] as int,
      choice,
      choiceIndex,
    );

    if (!mounted) return;

    if (result == null) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your choice. Please try again.'),
        ),
      );
      return;
    }

    if (result['completed'] == true) {
      await DailyProgressService().markReadingDone();
      if (mounted) await ActivityReward.grant(context, 'STORY');
      final worldState = await _service.getWorldState(widget.sessionId);
      if (!mounted) return;
      final done = await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => StoryCompletionScreen(
            worldState: worldState ?? {},
            storyTitle: widget.storyTitle,
            sessionId: widget.sessionId,
          ),
        ),
      );
      if (done == true && mounted) Navigator.pop(context, true);
    } else {
      var nextBeat = result['next_beat'] as Map<String, dynamic>?;
      if (nextBeat == null && result['next_beat_ready'] == false) {
        final nextNum = (_beat['beat_number'] as int) + 1;
        nextBeat = await _service.pollBeat(widget.sessionId, nextNum);
      }
      if (nextBeat == null) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'The next part is still being written... Please wait a moment and try again.',
              ),
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      final nextBeatNumber = nextBeat['beat_number'] as int? ?? (_beat['beat_number'] as int) + 1;
      await DailyProgressService().markBeatRead(nextBeatNumber);

      await _fadeCtrl.reverse();
      if (!mounted) return;

      setState(() {
        _beat = nextBeat!;
        _imageBytes = null;
        _isSubmitting = false;
      });

      // Image and text start together for the new beat.
      _decodeImageAsync(_beat);
      _fadeCtrl.forward();
      _startTypewriter(_beat['narrative_text'] as String? ?? '');
    }
  }

  Future<void> _onFinishTapped() async => _onChoiceTapped('');

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final beatNumber = _beat['beat_number'] as int? ?? 1;
    final beatType = _beat['beat_type'] as String? ?? '';
    final choicePrompt = _beat['choice_prompt'] as String? ?? '';
    final choiceOptions = List<String>.from(_beat['choice_options'] ?? []);
    final isFinalBeat = beatNumber >= 5;

    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: StoryBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StoryStarField(count: 12),

            CustomScrollView(
                slivers: [
                  // ── App bar with scene image (NO fade — shows immediately) ─
                  SliverAppBar(
                    expandedHeight: 280,
                    pinned: true,
                    backgroundColor: AppTheme.bgDeepest,
                    foregroundColor: Colors.white,
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.storyTitle,
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Part $beatNumber of 5  ·  ${_beatLabel(beatType)}',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            color: AppTheme.white60,
                          ),
                        ),
                      ],
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildSceneImage(),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.45, 1.0],
                                colors: [Colors.transparent, AppTheme.bgDeepest],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _BeatProgressDots(current: beatNumber),
                          const SizedBox(height: 24),

                          // ── Narrative card ─────────────────────────────
                          GestureDetector(
                            onTap: _skipTypewriter,
                            child: StoryGlassCard(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _textFullyRevealed
                                      ? Text(
                                          _displayedText,
                                          style: AppTheme.storyBodyStyle,
                                        )
                                      : BlinkingCursorText(
                                          text: _displayedText,
                                          style: AppTheme.storyBodyStyle,
                                        ),
                                  if (!_textFullyRevealed) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      'Tap to read all at once',
                                      style: GoogleFonts.nunito(
                                        fontSize: 12,
                                        color: AppTheme.white60,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),

                          // ── Choices ────────────────────────────────────
                          AnimatedOpacity(
                            opacity: _choicesVisible ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 500),
                            child: AnimatedSlide(
                              offset: _choicesVisible
                                  ? Offset.zero
                                  : const Offset(0, 0.08),
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeOut,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!isFinalBeat &&
                                      choiceOptions.isNotEmpty) ...[
                                    Text(
                                      choicePrompt.isNotEmpty
                                          ? choicePrompt
                                          : 'What happens next?',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ...choiceOptions.asMap().entries.map(
                                      (entry) => Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _ChoiceButton(
                                          label: entry.value,
                                          onTap: _isSubmitting
                                              ? null
                                              : () => _onChoiceTapped(
                                                    entry.value,
                                                    choiceIndex: entry.key,
                                                  ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (isFinalBeat)
                                    StoryGoldButton(
                                      label: 'See the End! 🌟',
                                      fullWidth: true,
                                      fontSize: 20,
                                      isLoading: _isSubmitting,
                                      onTap: _isSubmitting ? null : _onFinishTapped,
                                    ),
                                ],
                              ),
                            ),
                          ),

                          if (_isSubmitting && !isFinalBeat)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Column(
                                children: [
                                  const SizedBox(
                                    height: 28,
                                    width: 28,
                                    child: CircularProgressIndicator(
                                      color: AppTheme.ctaAmber,
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Writing the next part…',
                                    style: GoogleFonts.nunito(
                                      fontSize: 13,
                                      color: AppTheme.white60,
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

            // Gold flash overlay on choice tap
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _choiceFlashOpacity,
                duration: const Duration(milliseconds: 300),
                child: Container(color: AppTheme.ctaAmber),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _buildSceneImage() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: _imageBytes != null
          ? Image.memory(
              _imageBytes!,
              key: const ValueKey('scene-image'),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            )
          : const _SceneImagePlaceholder(key: ValueKey('placeholder')),
    );
  }

  String _beatLabel(String beatType) {
    const labels = {
      'encounter': 'The Meeting',
      'obstacle': 'The Challenge',
      'choice': 'The Decision',
      'consequence': 'What Happened',
      'resolution': 'The Ending',
    };
    return labels[beatType] ?? beatType;
  }
}

// ── Animated placeholder shown when a beat has no image (failed generation) ────

class _SceneImagePlaceholder extends StatefulWidget {
  const _SceneImagePlaceholder({super.key});

  @override
  State<_SceneImagePlaceholder> createState() => _SceneImagePlaceholderState();
}

class _SceneImagePlaceholderState extends State<_SceneImagePlaceholder>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.skyBackground,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _opacity,
            builder: (_, __) => Opacity(
              opacity: _opacity.value,
              child: const Icon(
                Icons.auto_stories,
                color: Colors.white,
                size: 64,
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: _opacity,
            builder: (_, __) => Opacity(
              opacity: _opacity.value,
              child: Text(
                'Painting the scene…',
                style: GoogleFonts.nunito(
                  color: Colors.white70,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Beat progress dots ─────────────────────────────────────────────────────────

class _BeatProgressDots extends StatelessWidget {
  final int current;
  const _BeatProgressDots({required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final active = i + 1 == current;
        final done = i + 1 < current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 5),
          width: active ? 28 : 10,
          height: 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: active
                ? const LinearGradient(
                    colors: [AppTheme.ctaGold, AppTheme.ctaAmber],
                  )
                : null,
            color: done ? AppTheme.bgViolet : (active ? null : AppTheme.white25),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppTheme.ctaAmber.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: done
              ? const Icon(Icons.check, color: Colors.white, size: 8)
              : null,
        );
      }),
    );
  }
}

// ── Choice button ──────────────────────────────────────────────────────────────

class _ChoiceButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _ChoiceButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: AppTheme.surfaceGlass,
              borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
              border: Border.all(
                color: onTap != null ? AppTheme.white25 : AppTheme.white08,
              ),
            ),
            child: Row(
              children: [
                Text(
                  '★',
                  style: TextStyle(
                    color: onTap != null ? AppTheme.ctaGold : AppTheme.white25,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: onTap != null ? Colors.white : AppTheme.white60,
                    ),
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
