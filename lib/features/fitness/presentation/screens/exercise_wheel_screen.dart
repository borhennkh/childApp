import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/exercise_definition.dart';
import '../view_models/fitness_view_model.dart';
import 'exercise_tutorial_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Wheel colors — one per slice
// ─────────────────────────────────────────────────────────────────────────────
const _kSliceColors = [
  Color(0xFF6366F1), // indigo  — jumping jack
  Color(0xFFEC4899), // pink    — squat
  Color(0xFFF59E0B), // amber   — sumo high pull
];

// ─────────────────────────────────────────────────────────────────────────────

class ExerciseWheelScreen extends StatefulWidget {
  const ExerciseWheelScreen({super.key});

  @override
  State<ExerciseWheelScreen> createState() => _ExerciseWheelScreenState();
}

class _ExerciseWheelScreenState extends State<ExerciseWheelScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _spinCtrl;
  late Animation<double> _spinAnim;

  bool _hasSpun = false;
  bool _showCard = false;

  static const int _numSlices = 3;
  static const double _sliceAngle = 2 * math.pi / _numSlices;

  @override
  void initState() {
    super.initState();

    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    // Schedule spin after frame so we have the vm data
    WidgetsBinding.instance.addPostFrameCallback((_) => _startSpin());
  }

  void _startSpin() {
    final vm = context.read<FitnessViewModel>();
    final selectedIndex = vm.dailyResponse?.selectedIndex ?? 0;

    // Total rotation: 4 full spins + correction to land selected slice at top.
    // Correction: rotating (numSlices - selectedIndex) % numSlices slices CW
    final correction = ((_numSlices - selectedIndex) % _numSlices) * _sliceAngle;
    final totalRotation = 4 * 2 * math.pi + correction;

    _spinAnim = Tween<double>(begin: 0.0, end: totalRotation).animate(
      CurvedAnimation(parent: _spinCtrl, curve: Curves.easeOutCubic),
    );

    _spinCtrl
      ..reset()
      ..forward().then((_) {
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        setState(() {
          _hasSpun = true;
          _showCard = true;
        });
      });
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  void _onLetsTrain(BuildContext context, FitnessViewModel vm) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ExerciseTutorialScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FitnessViewModel>();
    final daily = vm.dailyResponse;
    final exercise = daily?.exercise;
    final wheelOptions = daily?.wheelOptions ?? [];

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: DecoratedBox(decoration: AppTheme.skyBackground)),
          SafeArea(
            child: Column(
              children: [
                // ── Back ─────────────────────────────────────────────────────
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white70, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),

                // ── Title ────────────────────────────────────────────────────
                Text(
                  'Spin your exercise!',
                  style: GoogleFonts.nunito(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _hasSpun ? 'You got it!' : 'Spinning...',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white60,
                  ),
                ),

                const Spacer(),

                // ── Wheel ────────────────────────────────────────────────────
                Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // Wheel body
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: AnimatedBuilder(
                        animation: _spinCtrl,
                        builder: (_, __) {
                          final rotation = _spinCtrl.isAnimating || _hasSpun
                              ? (_spinAnim.value)
                              : 0.0;
                          return Transform.rotate(
                            angle: rotation,
                            child: _WheelPainterWidget(
                              wheelOptions: wheelOptions.isEmpty
                                  ? kExerciseRotation
                                      .map((e) => {'name': e.name, 'emoji': e.emoji})
                                      .toList()
                                  : wheelOptions
                                      .map((e) => {'name': e.name, 'emoji': e.emoji})
                                      .toList(),
                            ),
                          );
                        },
                      ),
                    ),

                    // Pointer arrow at top (12 o'clock)
                    Positioned(
                      top: 0,
                      child: Container(
                        width: 0,
                        height: 0,
                        decoration: const BoxDecoration(),
                        child: CustomPaint(
                          painter: _ArrowPainter(),
                          size: const Size(28, 28),
                        ),
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                // ── Result card ───────────────────────────────────────────────
                AnimatedOpacity(
                  opacity: _showCard ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 400),
                  child: AnimatedSlide(
                    offset: _showCard ? Offset.zero : const Offset(0, 0.2),
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: AppTheme.glassCard(radius: 20),
                        child: Row(
                          children: [
                            Text(
                              exercise?.emoji ?? '⭐',
                              style: const TextStyle(fontSize: 44),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    exercise?.displayName ?? '',
                                    style: GoogleFonts.nunito(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${vm.targetReps} reps',
                                    style: GoogleFonts.nunito(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.ctaGold,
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
                ),

                const SizedBox(height: 24),

                // ── Let's Train button ────────────────────────────────────────
                AnimatedOpacity(
                  opacity: _showCard ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 500),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                    child: _TrainButton(
                      onTap: _showCard
                          ? () => _onLetsTrain(context, vm)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Wheel painter
// ─────────────────────────────────────────────────────────────────────────────

class _WheelPainterWidget extends StatelessWidget {
  final List<Map<String, String>> wheelOptions;

  const _WheelPainterWidget({required this.wheelOptions});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 280,
      child: CustomPaint(
        painter: _WheelPainter(options: wheelOptions),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<Map<String, String>> options;

  _WheelPainter({required this.options});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final numSlices = options.length.clamp(1, _kSliceColors.length);
    final sliceAngle = 2 * math.pi / numSlices;

    // Draw each slice
    for (int i = 0; i < numSlices; i++) {
      final startAngle = -math.pi / 2 + i * sliceAngle;

      // Fill
      final paint = Paint()
        ..color = _kSliceColors[i % _kSliceColors.length]
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        paint,
      );

      // Stroke
      final strokePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        strokePaint,
      );

      // Emoji + short name drawn at slice center
      final midAngle = startAngle + sliceAngle / 2;
      final labelRadius = radius * 0.62;
      final labelPos = Offset(
        center.dx + labelRadius * math.cos(midAngle),
        center.dy + labelRadius * math.sin(midAngle),
      );

      final emoji = options[i]['emoji'] ?? '';
      final name  = _shortName(options[i]['name'] ?? '');

      // Draw emoji
      final emojiPainter = TextPainter(
        text: TextSpan(text: emoji, style: const TextStyle(fontSize: 26)),
        textDirection: TextDirection.ltr,
      )..layout();
      emojiPainter.paint(
        canvas,
        Offset(labelPos.dx - emojiPainter.width / 2,
            labelPos.dy - emojiPainter.height - 2),
      );

      // Draw short name
      final namePainter = TextPainter(
        text: TextSpan(
          text: name,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: 72);
      namePainter.paint(
        canvas,
        Offset(labelPos.dx - namePainter.width / 2, labelPos.dy + 2),
      );
    }

    // Outer ring
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius, ringPaint);

    // Center hub
    canvas.drawCircle(center, 18,
        Paint()..color = const Color(0xFF1F1762));
    canvas.drawCircle(center, 18,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  String _shortName(String full) {
    final words = full.split(' ');
    if (words.length == 1) return full;
    // Return first two words, max 10 chars each
    return words.take(2).map((w) => w.length > 9 ? '${w.substring(0, 8)}.' : w).join('\n');
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.options != options;
}

// ─────────────────────────────────────────────────────────────────────────────
// Arrow pointer (triangle pointing down, sits at top of wheel)
// ─────────────────────────────────────────────────────────────────────────────

class _ArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.ctaGold
      ..style = PaintingStyle.fill;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    // Triangle: tip points down (toward wheel center)
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(28, 0)
      ..lineTo(14, 24)
      ..close();

    canvas.drawPath(path, shadowPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => false;
}

// ─────────────────────────────────────────────────────────────────────────────

class _TrainButton extends StatefulWidget {
  final VoidCallback? onTap;
  const _TrainButton({this.onTap});

  @override
  State<_TrainButton> createState() => _TrainButtonState();
}

class _TrainButtonState extends State<_TrainButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap!();
            }
          : null,
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: enabled
                ? const LinearGradient(
                    colors: AppTheme.ctaGradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: enabled ? null : AppTheme.surfaceGlass,
            borderRadius: BorderRadius.circular(20),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppTheme.ctaAmber.withValues(alpha: 0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    )
                  ]
                : null,
          ),
          child: Text(
            "Let's Train! 💪",
            style: GoogleFonts.nunito(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: enabled
                  ? const Color(0xFF3D1A00)
                  : AppTheme.white60,
            ),
          ),
        ),
      ),
    );
  }
}
