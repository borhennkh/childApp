import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';

// ── Ambient background (sky gradient + two soft orbs) ─────────────────────────

class StoryBackground extends StatelessWidget {
  final Widget child;
  const StoryBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.skyBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(top: -100, left: -80, child: _Orb(AppTheme.bgViolet, 320)),
          Positioned(bottom: -80, right: -60, child: _Orb(AppTheme.bgDeep, 280)),
          child,
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final Color color;
  final double size;
  const _Orb(this.color, this.size);

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
      ),
    ),
  );
}

// ── Animated star field ────────────────────────────────────────────────────────

class StoryStarField extends StatefulWidget {
  final int count;
  const StoryStarField({super.key, this.count = 18});

  @override
  State<StoryStarField> createState() => _StoryStarFieldState();
}

class _StoryStarFieldState extends State<StoryStarField>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late List<_Star> _stars;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    _stars = List.generate(
      widget.count,
      (_) => _Star(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: 1.4 + rng.nextDouble() * 2.0,
        speed: 0.02 + rng.nextDouble() * 0.03,
        opacity: 0.3 + rng.nextDouble() * 0.6,
      ),
    );
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => CustomPaint(
        size: Size.infinite,
        painter: _StarPainter(_stars, _ctrl.value),
      ),
    );
  }
}

class _Star {
  final double x, y, size, speed, opacity;
  const _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}

class _StarPainter extends CustomPainter {
  final List<_Star> stars;
  final double t;
  _StarPainter(this.stars, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in stars) {
      final dy = (s.y - s.speed * t) % 1.0;
      final twinkle = 0.6 + 0.4 * math.sin(t * math.pi * 2 + s.x * 10);
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: (s.opacity * twinkle).clamp(0.0, 1.0));
      canvas.drawCircle(
        Offset(s.x * size.width, dy * size.height),
        s.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => true;
}

// ── Gold CTA button ────────────────────────────────────────────────────────────

class StoryGoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double fontSize;
  final bool fullWidth;
  final bool isLoading;

  const StoryGoldButton({
    super.key,
    required this.label,
    this.onTap,
    this.fontSize = 20,
    this.fullWidth = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 40),
        decoration: BoxDecoration(
          gradient: onTap != null
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: AppTheme.ctaGradientColors,
                )
              : null,
          color: onTap == null ? AppTheme.white25 : null,
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          boxShadow: onTap != null
              ? [
                  BoxShadow(
                    color: AppTheme.ctaAmber.withValues(alpha: 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Color(0xFF1A1040),
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A1040),
                ),
              ),
      ),
    );
  }
}

// ── Frosted glass card ─────────────────────────────────────────────────────────

class StoryGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? backgroundColor;

  const StoryGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 24,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding ?? const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: backgroundColor ?? AppTheme.surfaceGlass,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: AppTheme.white25),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ── Blinking text cursor ───────────────────────────────────────────────────────

class BlinkingCursorText extends StatefulWidget {
  final String text;
  final TextStyle style;

  const BlinkingCursorText({super.key, required this.text, required this.style});

  @override
  State<BlinkingCursorText> createState() => _BlinkingCursorTextState();
}

class _BlinkingCursorTextState extends State<BlinkingCursorText>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Text.rich(
        TextSpan(
          text: '${widget.text} ',
          style: widget.style,
          children: [
            TextSpan(
              text: '|',
              style: widget.style.copyWith(
                color: (widget.style.color ?? Colors.white)
                    .withValues(alpha: _ctrl.value),
                fontWeight: FontWeight.w100,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
