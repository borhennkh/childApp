import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'mascot_controller.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MoodStyle — pure data, no logic.
// Maps every Mood to its visual properties.
// ─────────────────────────────────────────────────────────────────────────────

class MoodStyle {
  const MoodStyle({
    required this.color,
    required this.orbGlowRadius,
    required this.orbGlowOpacity,
    required this.auraOpacity,
    required this.shake,
  });

  final Color  color;
  final double orbGlowRadius;
  final double orbGlowOpacity;
  final double auraOpacity;
  final bool   shake;

  static MoodStyle of(Mood mood) => switch (mood) {
    Mood.happy => const MoodStyle(
      color:         Color(0xFF57D97A), // soft green
      orbGlowRadius: 12,
      orbGlowOpacity: 0.65,
      auraOpacity:   0.13,
      shake:         false,
    ),
    Mood.neutral => const MoodStyle(
      color:         Color(0xFF4EB8FF), // calm blue
      orbGlowRadius: 8,
      orbGlowOpacity: 0.40,
      auraOpacity:   0.07,
      shake:         false,
    ),
    Mood.bored => const MoodStyle(
      color:         Color(0xFFFFAA33), // warm orange
      orbGlowRadius: 8,
      orbGlowOpacity: 0.35,
      auraOpacity:   0.09,
      shake:         false,
    ),
    Mood.annoyed => const MoodStyle(
      color:         Color(0xFFFF4F4F), // vivid red
      orbGlowRadius: 18,
      orbGlowOpacity: 0.80,
      auraOpacity:   0.20,
      shake:         true,
    ),
  };

  // Linear interpolation between two styles (used by TweenAnimationBuilder)
  static MoodStyle lerp(MoodStyle a, MoodStyle b, double t) => MoodStyle(
    color:          Color.lerp(a.color, b.color, t)!,
    orbGlowRadius:  _lerpDouble(a.orbGlowRadius,  b.orbGlowRadius,  t),
    orbGlowOpacity: _lerpDouble(a.orbGlowOpacity, b.orbGlowOpacity, t),
    auraOpacity:    _lerpDouble(a.auraOpacity,     b.auraOpacity,    t),
    shake:          t > 0.5 ? b.shake : a.shake,
  );

  static double _lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

// Custom Tween for MoodStyle — enables TweenAnimationBuilder<MoodStyle>
class _MoodStyleTween extends Tween<MoodStyle> {
  _MoodStyleTween({required MoodStyle begin, required MoodStyle end})
      : super(begin: begin, end: end);

  @override
  MoodStyle lerp(double t) => MoodStyle.lerp(begin!, end!, t);
}

// ─────────────────────────────────────────────────────────────────────────────
// MoodOrb
//
// A small floating circle that shows the mascot's current mood.
// • Breathes continuously (scale 0.92 ↔ 1.08, sine wave)
// • Shakes horizontally when annoyed
// • "Pops" with a quick scale burst on mood change
// • Color + glow transition smoothly via a single TweenAnimationBuilder
// • 1 AnimationController total
// ─────────────────────────────────────────────────────────────────────────────

class MoodOrb extends StatefulWidget {
  const MoodOrb({super.key, required this.moodNotifier});

  final ValueNotifier<Mood> moodNotifier;

  @override
  State<MoodOrb> createState() => _MoodOrbState();
}

class _MoodOrbState extends State<MoodOrb>
    with SingleTickerProviderStateMixin {
  // Single controller drives both breathing scale and shake offset
  late final AnimationController _ctrl;

  MoodStyle _prevStyle = MoodStyle.of(Mood.happy);
  MoodStyle _currStyle = MoodStyle.of(Mood.happy);

  // Pop effect state
  bool _popping = false;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    widget.moodNotifier.addListener(_onMoodChanged);
  }

  void _onMoodChanged() {
    if (!mounted) return;
    setState(() {
      _prevStyle = _currStyle;
      _currStyle = MoodStyle.of(widget.moodNotifier.value);
      _popping   = true;
    });
    // Settle pop after burst completes
    Future.delayed(const Duration(milliseconds: 280), () {
      if (mounted) setState(() => _popping = false);
    });
  }

  @override
  void dispose() {
    widget.moodNotifier.removeListener(_onMoodChanged);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<MoodStyle>(
      tween: _MoodStyleTween(begin: _prevStyle, end: _currStyle),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      builder: (context, style, _) {
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = _ctrl.value;

            // Smooth sine breathing: 0.92 → 1.08
            final breathe = 1.0 + 0.08 * math.sin(t * 2 * math.pi);

            // Shake: rapid horizontal oscillation, only when annoyed
            final shakeX = style.shake
                ? math.sin(t * 2 * math.pi * 7) * 2.5
                : 0.0;

            return AnimatedScale(
              scale: _popping ? 1.55 : 1.0,
              duration: Duration(milliseconds: _popping ? 110 : 320),
              curve: _popping ? Curves.easeOut : Curves.elasticOut,
              child: Transform.translate(
                offset: Offset(shakeX, 0),
                child: Transform.scale(
                  scale: breathe,
                  child: Container(
                    width:  20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: style.color,
                      boxShadow: [
                        // Core glow
                        BoxShadow(
                          color:       style.color.withOpacity(style.orbGlowOpacity),
                          blurRadius:  style.orbGlowRadius,
                          spreadRadius: style.orbGlowRadius / 3.5,
                        ),
                        // Outer halo
                        BoxShadow(
                          color:       style.color.withOpacity(style.orbGlowOpacity * 0.35),
                          blurRadius:  style.orbGlowRadius * 2.2,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MascotAura
//
// A large radial gradient circle rendered behind the mascot.
// Transitions smoothly between mood colors. No controller needed —
// TweenAnimationBuilder handles everything.
// ─────────────────────────────────────────────────────────────────────────────

class MascotAura extends StatefulWidget {
  const MascotAura({
    super.key,
    required this.moodNotifier,
    required this.size,
  });

  final ValueNotifier<Mood> moodNotifier;
  final double size;

  @override
  State<MascotAura> createState() => _MascotAuraState();
}

class _MascotAuraState extends State<MascotAura> {
  MoodStyle _prevStyle = MoodStyle.of(Mood.happy);
  MoodStyle _currStyle = MoodStyle.of(Mood.happy);

  @override
  void initState() {
    super.initState();
    widget.moodNotifier.addListener(_onMoodChanged);
  }

  void _onMoodChanged() {
    if (!mounted) return;
    setState(() {
      _prevStyle = _currStyle;
      _currStyle = MoodStyle.of(widget.moodNotifier.value);
    });
  }

  @override
  void dispose() {
    widget.moodNotifier.removeListener(_onMoodChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<MoodStyle>(
      tween: _MoodStyleTween(begin: _prevStyle, end: _currStyle),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      builder: (context, style, _) {
        return Container(
          width:  widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                style.color.withOpacity(style.auraOpacity),
                style.color.withOpacity(style.auraOpacity * 0.45),
                style.color.withOpacity(0),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        );
      },
    );
  }
}
