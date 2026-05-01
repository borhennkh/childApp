import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../story/widgets/story_shared_widgets.dart';
import '../../models/draw_config.dart';
import 'magic_draw_screen.dart';

class DrawingTaskScreen extends StatefulWidget {
  final String sessionId;
  final Map<String, dynamic> worldState;

  const DrawingTaskScreen({
    super.key,
    required this.sessionId,
    required this.worldState,
  });

  @override
  State<DrawingTaskScreen> createState() => _DrawingTaskScreenState();
}

class _DrawingTaskScreenState extends State<DrawingTaskScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _iconScale;
  late Animation<double> _cardFade;
  late Animation<double> _btnFade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _iconScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.45, curve: Curves.elasticOut)),
    );
    _cardFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.30, 0.65, curve: Curves.easeOut),
    );
    _btnFade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.60, 1.0, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _buildTask() {
    final characters = (widget.worldState['characters'] as List?)?.cast<dynamic>() ?? [];
    if (characters.isEmpty) return 'Draw your favorite story character!';
    final first = characters.first;
    if (first is! Map) return 'Draw your favorite story character!';
    final name = (first['name'] as String?) ?? 'the hero';
    final species = (first['species'] as String?) ?? 'creature';
    return 'Draw $name the $species!';
  }

  String _speciesEmoji() {
    final characters = (widget.worldState['characters'] as List?)?.cast<dynamic>() ?? [];
    if (characters.isEmpty) return '🎨';
    final first = characters.first;
    if (first is! Map) return '🎨';
    final species = ((first['species'] as String?) ?? '').toLowerCase();
    const map = {
      'fox': '🦊', 'lion': '🦁', 'bear': '🐻', 'rabbit': '🐰', 'wolf': '🐺',
      'deer': '🦌', 'owl': '🦉', 'cat': '🐱', 'dog': '🐶', 'bird': '🐦',
      'penguin': '🐧', 'turtle': '🐢', 'dragon': '🐉', 'unicorn': '🦄',
      'elephant': '🐘', 'horse': '🐴', 'fish': '🐟',
    };
    for (final entry in map.entries) {
      if (species.contains(entry.key)) return entry.value;
    }
    return '🎨';
  }

  @override
  Widget build(BuildContext context) {
    final task = _buildTask();
    final emoji = _speciesEmoji();
    final theme = (widget.worldState['theme'] as String?) ?? '';

    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: StoryBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StoryStarField(count: 16),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(),

                    // Emoji icon with elastic pop-in
                    ScaleTransition(
                      scale: _iconScale,
                      child: Text(
                        emoji,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 80),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Task card
                    FadeTransition(
                      opacity: _cardFade,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.12),
                          end: Offset.zero,
                        ).animate(_cardFade),
                        child: StoryGlassCard(
                          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('🎨', style: TextStyle(fontSize: 20)),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Your Drawing Challenge',
                                    style: GoogleFonts.nunito(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.white60,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              ShaderMask(
                                shaderCallback: (bounds) => const LinearGradient(
                                  colors: AppTheme.ctaGradientColors,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ).createShader(bounds),
                                child: Text(
                                  task,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.nunito(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              if (theme.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'From your $theme adventure',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppTheme.white60,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              Text(
                                'Use your hand to draw, then tap "Bring To Life" — and watch the magic happen! ✨',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.nunito(
                                  fontSize: 14,
                                  color: AppTheme.white80,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Start button
                    FadeTransition(
                      opacity: _btnFade,
                      child: StoryGoldButton(
                        label: 'Start Drawing 🖐️',
                        fullWidth: true,
                        fontSize: 20,
                        onTap: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => MagicDrawScreen(
                                config: DrawConfig.dailyTask(
                                  prompt: task,
                                  sessionId: widget.sessionId,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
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
