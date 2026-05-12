import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'mascot_controller.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Particle shapes
// ─────────────────────────────────────────────────────────────────────────────

// Not private — MoodVfxStyle exposes particleShape publicly.
enum VfxParticleShape { star, spark, drop, circle }

// ─────────────────────────────────────────────────────────────────────────────
// MoodVfxStyle — all visual parameters per mood, with lerp support
// ─────────────────────────────────────────────────────────────────────────────

class MoodVfxStyle {
  const MoodVfxStyle({
    required this.auraColor,
    required this.auraCore,
    required this.auraIntensity,
    required this.pulseAmplitude,
    required this.pulseSpeed,
    required this.particleCount,
    required this.particleColor,
    required this.particleGlow,
    required this.particleSize,
    required this.particleDrift,   // positive = up, negative = down
    required this.particleWobble,
    required this.particleOpacity,
    required this.particleShape,
    required this.emoji,
  });

  final Color  auraColor;
  final Color  auraCore;
  final double auraIntensity;
  final double pulseAmplitude;
  final double pulseSpeed;

  final int          particleCount;
  final Color        particleColor;
  final Color        particleGlow;
  final double       particleSize;
  final double       particleDrift;
  final double       particleWobble;
  final double       particleOpacity;
  final VfxParticleShape       particleShape;
  final String       emoji;

  // ── Mood presets ───────────────────────────────────────────────────────────

  static MoodVfxStyle of(Mood mood) => switch (mood) {
    Mood.happy => const MoodVfxStyle(
      auraColor:       Color(0xFF3DD68C),  // spring green
      auraCore:        Color(0xFFFFD54F),  // warm gold inner
      auraIntensity:   0.72,
      pulseAmplitude:  0.07,
      pulseSpeed:      1.1,
      particleCount:   8,
      particleColor:   Color(0xFFFFEE58),  // bright yellow stars
      particleGlow:    Color(0xFFFFCA28),
      particleSize:    7.0,
      particleDrift:   0.42,
      particleWobble:  13.0,
      particleOpacity: 0.95,
      particleShape:   VfxParticleShape.star,
      emoji:           '😄',
    ),
    Mood.neutral => const MoodVfxStyle(
      auraColor:       Color(0xFF5BA3E8),
      auraCore:        Color(0xFF90CAF9),
      auraIntensity:   0.32,
      pulseAmplitude:  0.025,
      pulseSpeed:      0.6,
      particleCount:   3,
      particleColor:   Color(0xFFB3D9FF),
      particleGlow:    Color(0xFF64B5F6),
      particleSize:    5.0,
      particleDrift:   0.18,
      particleWobble:  5.0,
      particleOpacity: 0.58,
      particleShape:   VfxParticleShape.circle,
      emoji:           '😐',
    ),
    Mood.bored => const MoodVfxStyle(
      auraColor:       Color(0xFFBFA255),  // dull gold
      auraCore:        Color(0xFF9E8540),
      auraIntensity:   0.25,
      pulseAmplitude:  0.015,
      pulseSpeed:      0.35,
      particleCount:   4,
      particleColor:   Color(0xFFCCAA55),
      particleGlow:    Color(0xFFBB9940),
      particleSize:    6.0,
      particleDrift:   -0.20,             // teardrops fall down
      particleWobble:  4.0,
      particleOpacity: 0.52,
      particleShape:   VfxParticleShape.drop,
      emoji:           '😴',
    ),
    Mood.annoyed => const MoodVfxStyle(
      auraColor:       Color(0xFFFF3B3B),
      auraCore:        Color(0xFFFF8500),
      auraIntensity:   0.85,
      pulseAmplitude:  0.13,
      pulseSpeed:      2.2,
      particleCount:   9,
      particleColor:   Color(0xFFFF7043),
      particleGlow:    Color(0xFFFFAB40),
      particleSize:    5.0,
      particleDrift:   0.58,
      particleWobble:  28.0,              // chaotic horizontal
      particleOpacity: 0.94,
      particleShape:   VfxParticleShape.spark,
      emoji:           '😤',
    ),
  };

  // ── Lerp ──────────────────────────────────────────────────────────────────

  static MoodVfxStyle lerp(MoodVfxStyle a, MoodVfxStyle b, double t) =>
      MoodVfxStyle(
        auraColor:       Color.lerp(a.auraColor,      b.auraColor,      t)!,
        auraCore:        Color.lerp(a.auraCore,        b.auraCore,       t)!,
        auraIntensity:   _d(a.auraIntensity,   b.auraIntensity,   t),
        pulseAmplitude:  _d(a.pulseAmplitude,  b.pulseAmplitude,  t),
        pulseSpeed:      _d(a.pulseSpeed,      b.pulseSpeed,      t),
        particleCount:   t < 0.5 ? a.particleCount : b.particleCount,
        particleColor:   Color.lerp(a.particleColor,  b.particleColor,  t)!,
        particleGlow:    Color.lerp(a.particleGlow,   b.particleGlow,   t)!,
        particleSize:    _d(a.particleSize,    b.particleSize,    t),
        particleDrift:   _d(a.particleDrift,   b.particleDrift,   t),
        particleWobble:  _d(a.particleWobble,  b.particleWobble,  t),
        particleOpacity: _d(a.particleOpacity, b.particleOpacity, t),
        particleShape:   t < 0.5 ? a.particleShape : b.particleShape,
        emoji:           t < 0.5 ? a.emoji : b.emoji,
      );

  static double _d(double a, double b, double t) => a + (b - a) * t;
}

// ─────────────────────────────────────────────────────────────────────────────
// _ParticleData — immutable seed; position/opacity computed per-frame from this
// ─────────────────────────────────────────────────────────────────────────────

class _ParticleData {
  const _ParticleData({
    required this.baseX,
    required this.baseY,
    required this.phase,
    required this.size,
    required this.driftY,
    required this.wobbleX,
    required this.wobblePeriod,
    required this.shape,
  });

  final double baseX;
  final double baseY;
  final double phase;         // 0–1 stagger offset
  final double size;
  final double driftY;        // total travel (px), negative = falls
  final double wobbleX;       // ± horizontal amplitude
  final double wobblePeriod;  // horizontal oscillation speed
  final VfxParticleShape shape;
}

// ─────────────────────────────────────────────────────────────────────────────
// Path builders — all centered at Offset.zero for easy canvas rotation
// ─────────────────────────────────────────────────────────────────────────────

Path _buildStar(double r) {
  final inner = r * 0.40;
  final path  = Path();
  for (int i = 0; i < 10; i++) {
    final angle = i * math.pi / 5 - math.pi / 2;
    final rad   = i.isEven ? r : inner;
    final p     = Offset(rad * math.cos(angle), rad * math.sin(angle));
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

Path _buildSpark(double r) {
  // Compact lightning-bolt shape
  return Path()
    ..moveTo( r * 0.26,  -r)
    ..lineTo(-r * 0.06,  -r * 0.08)
    ..lineTo( r * 0.32,  -r * 0.08)
    ..lineTo(-r * 0.26,   r)
    ..lineTo( r * 0.06,   r * 0.08)
    ..lineTo(-r * 0.32,   r * 0.08)
    ..close();
}

Path _buildDrop(double r) {
  // Teardrop: pointed tip at top, round base at bottom
  return Path()
    ..moveTo(0, -r)
    ..cubicTo( r * 0.85, -r * 0.25,  r * 0.70,  r * 0.60, 0,  r)
    ..cubicTo(-r * 0.70,  r * 0.60, -r * 0.85, -r * 0.25, 0, -r);
}

// ─────────────────────────────────────────────────────────────────────────────
// _AuraPainter — two-layer radial gradient behind the mascot
//   outer halo : large, soft mood colour
//   inner core : smaller, brighter accent colour
// Both breathe with the controller value.
// ─────────────────────────────────────────────────────────────────────────────

class _AuraPainter extends CustomPainter {
  const _AuraPainter({required this.style, required this.t});

  final MoodVfxStyle style;
  final double t; // controller value 0–1

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR  = size.shortestSide / 2;
    final pulse  = 1.0 + style.pulseAmplitude *
        math.sin(t * 2 * math.pi * style.pulseSpeed);
    final r = baseR * pulse;
    final i = style.auraIntensity;

    // Outer halo
    canvas.drawCircle(
      center, r,
      Paint()
        ..shader = RadialGradient(colors: [
          style.auraColor.withOpacity(i * 0.58),
          style.auraColor.withOpacity(i * 0.22),
          style.auraColor.withOpacity(0),
        ], stops: const [0.0, 0.52, 1.0])
        .createShader(Rect.fromCircle(center: center, radius: r)),
    );

    // Inner bright core — creates depth
    final cR = r * 0.46;
    canvas.drawCircle(
      center, cR,
      Paint()
        ..shader = RadialGradient(colors: [
          style.auraCore.withOpacity(i * 0.48),
          style.auraCore.withOpacity(i * 0.12),
          style.auraCore.withOpacity(0),
        ], stops: const [0.0, 0.50, 1.0])
        .createShader(Rect.fromCircle(center: center, radius: cR)),
    );
  }

  @override
  bool shouldRepaint(_AuraPainter o) =>
      o.t != t || o.style.auraColor != style.auraColor;
}

// ─────────────────────────────────────────────────────────────────────────────
// _FxFrontPainter — burst rings + shaped particles, drawn in a single pass
//
// Burst: fires on mood change, 2 expanding rings + 8 rays, ~550 ms
// Particles: mood-specific shapes, independent phases, glow + core
// ─────────────────────────────────────────────────────────────────────────────

class _FxFrontPainter extends CustomPainter {
  const _FxFrontPainter({
    required this.particles,
    required this.style,
    required this.t,
    required this.burstProgress, // 0→1, 1 = done
  });

  final List<_ParticleData> particles;
  final MoodVfxStyle        style;
  final double              t;
  final double              burstProgress;

  @override
  void paint(Canvas canvas, Size size) {
    _paintBurst(canvas, size);
    _paintParticles(canvas, size);
  }

  void _paintBurst(Canvas canvas, Size size) {
    if (burstProgress >= 1.0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final eased  = Curves.easeOut.transform(burstProgress);
    final maxR   = size.shortestSide * 0.52;

    // Ring 1 — primary colour, expands fast
    final op1 = (1.0 - eased) * 0.92;
    if (op1 > 0.01) {
      canvas.drawCircle(center, maxR * eased,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.5 * (1.0 - burstProgress)
            ..color = style.auraColor.withOpacity(op1));
    }

    // Ring 2 — core colour, slightly delayed
    if (burstProgress > 0.12) {
      final p2 = ((burstProgress - 0.12) / 0.88).clamp(0.0, 1.0);
      final e2 = Curves.easeOut.transform(p2);
      canvas.drawCircle(center, maxR * 0.82 * e2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0 * (1.0 - p2)
            ..color = style.auraCore.withOpacity((1.0 - e2) * 0.72));
    }

    // 8 rays shooting outward
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8 * (1.0 - burstProgress)
      ..color = style.particleColor.withOpacity((1.0 - eased) * 0.88);

    const rayCount = 8;
    for (int i = 0; i < rayCount; i++) {
      final angle  = i * 2 * math.pi / rayCount + math.pi / 8;
      final innerR = maxR * 0.10;
      final outerR = maxR * 0.55 * eased;
      if (outerR <= innerR) continue;
      canvas.drawLine(
        center + Offset(math.cos(angle) * innerR, math.sin(angle) * innerR),
        center + Offset(math.cos(angle) * outerR, math.sin(angle) * outerR),
        rayPaint,
      );
    }
  }

  void _paintParticles(Canvas canvas, Size size) {
    final glowPaint = Paint()..style = PaintingStyle.fill;
    final corePaint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final localT = (t + p.phase) % 1.0;

      // sin curve: natural fade-in → peak → fade-out over one cycle
      final opacity =
          math.sin(localT * math.pi).clamp(0.0, 1.0) * style.particleOpacity;
      if (opacity < 0.02) continue;

      // Position
      final yDrift = localT * p.driftY; // negative driftY → falls
      final wobble = p.wobbleX *
          math.sin(localT * 2 * math.pi * p.wobblePeriod);
      final pos = Offset(p.baseX + wobble, p.baseY - yDrift);

      // Outer glow (no rotation — always circular)
      glowPaint.color = style.particleGlow.withOpacity(opacity * 0.32);
      canvas.drawCircle(pos, p.size * 2.4, glowPaint);
      glowPaint.color = style.particleGlow.withOpacity(opacity * 0.58);
      canvas.drawCircle(pos, p.size * 1.5, glowPaint);

      // Shaped core (rotates over lifetime for stars and sparks)
      corePaint.color = style.particleColor.withOpacity(opacity);

      if (p.shape == VfxParticleShape.circle) {
        canvas.drawCircle(pos, p.size, corePaint);
      } else {
        final rotation = p.shape == VfxParticleShape.drop
            ? 0.0 // drops fall straight
            : localT * math.pi * (p.shape == VfxParticleShape.star ? 2.0 : 4.0);

        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(rotation);
        canvas.drawPath(
          switch (p.shape) {
            VfxParticleShape.star   => _buildStar(p.size),
            VfxParticleShape.spark  => _buildSpark(p.size),
            VfxParticleShape.drop   => _buildDrop(p.size),
            VfxParticleShape.circle => Path()
              ..addOval(Rect.fromCircle(center: Offset.zero, radius: p.size)),
          },
          corePaint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_FxFrontPainter o) =>
      o.t != t ||
      o.burstProgress != burstProgress ||
      o.style.particleColor != style.particleColor;
}

// ─────────────────────────────────────────────────────────────────────────────
// MascotVfxLayer — the public widget
//
// Wraps the mascot child in a three-layer VFX system:
//   1. Aura (CustomPaint, behind)
//   2. child — the Rive widget; receives all taps normally
//   3. Particles + burst (CustomPaint, in front)
//   4. Emoji label — floats up + fades on mood change
//
// CRITICAL: layers 1, 3, 4 are wrapped in IgnorePointer so they
// never intercept touches. Layer 2 (the mascot) receives all taps.
//
// Performance:
//   • 1 AnimationController drives everything
//   • Transitions use DateTime delta — no extra timers
//   • 2 CustomPaint calls per frame — no widget-per-particle overhead
// ─────────────────────────────────────────────────────────────────────────────

class MascotVfxLayer extends StatefulWidget {
  const MascotVfxLayer({
    super.key,
    required this.moodNotifier,
    required this.mascotSize,
    required this.child,
  });

  final ValueNotifier<Mood> moodNotifier;
  final double              mascotSize;
  final Widget              child;

  @override
  State<MascotVfxLayer> createState() => _MascotVfxLayerState();
}

class _MascotVfxLayerState extends State<MascotVfxLayer>
    with SingleTickerProviderStateMixin {
  // ── Single controller drives aura pulse + all particle motion ─────────────
  late final AnimationController _ctrl;

  // ── Style state ───────────────────────────────────────────────────────────
  MoodVfxStyle _prevStyle = MoodVfxStyle.of(Mood.happy);
  MoodVfxStyle _currStyle = MoodVfxStyle.of(Mood.happy);

  // Start time of last mood change — drives all time-based effects.
  // No timers needed; AnimatedBuilder already ticks every frame.
  DateTime? _changeTime;

  // ── Effect durations ──────────────────────────────────────────────────────
  static const _blendMs      = 700;   // style colour blend
  static const _burstMs      = 550;   // burst ring + rays
  static const _labelFadeIn  = 280;
  static const _labelHold    = 1400;
  static const _labelFadeOut = 600;
  static const _labelTotal   = _labelFadeIn + _labelHold + _labelFadeOut;

  // ── Particles ─────────────────────────────────────────────────────────────
  late List<_ParticleData> _particles;
  final math.Random        _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5400),
    )..repeat();

    _particles = _spawnParticles(MoodVfxStyle.of(Mood.happy));
    widget.moodNotifier.addListener(_onMoodChanged);
  }

  void _onMoodChanged() {
    if (!mounted) return;
    final newMood  = widget.moodNotifier.value;
    final newStyle = MoodVfxStyle.of(newMood);
    setState(() {
      _prevStyle  = _computeStyle(_elapsed);
      _currStyle  = newStyle;
      _changeTime = DateTime.now();
      _particles  = _spawnParticles(newStyle);
    });
  }

  @override
  void dispose() {
    widget.moodNotifier.removeListener(_onMoodChanged);
    _ctrl.dispose();
    super.dispose();
  }

  // ── Time helpers (computed per-frame inside AnimatedBuilder) ──────────────

  double get _elapsed {
    if (_changeTime == null) return double.infinity;
    return DateTime.now().difference(_changeTime!).inMilliseconds.toDouble();
  }

  MoodVfxStyle _computeStyle(double elapsed) {
    final t = (elapsed / _blendMs).clamp(0.0, 1.0);
    return MoodVfxStyle.lerp(_prevStyle, _currStyle,
        Curves.easeInOut.transform(t));
  }

  double _computeBurst(double elapsed) =>
      (elapsed / _burstMs).clamp(0.0, 1.0);

  double _computeLabelAlpha(double elapsed) {
    if (elapsed.isInfinite) return 0.0;
    if (elapsed < _labelFadeIn)              return elapsed / _labelFadeIn;
    if (elapsed < _labelFadeIn + _labelHold) return 1.0;
    if (elapsed < _labelTotal) {
      return 1.0 - (elapsed - _labelFadeIn - _labelHold) / _labelFadeOut;
    }
    return 0.0;
  }

  // Emoji rises continuously while visible (simple linear lift)
  double _computeLabelTop(double elapsed) {
    final t = (elapsed / _labelTotal).clamp(0.0, 1.0);
    // starts just above mascot top edge, floats up by 20 % of mascot height
    return -widget.mascotSize * 0.09 - t * widget.mascotSize * 0.20;
  }

  // ── Particle spawning ─────────────────────────────────────────────────────

  List<_ParticleData> _spawnParticles(MoodVfxStyle style) {
    final cx = widget.mascotSize / 2;
    final cy = widget.mascotSize / 2;
    // Teardrops spawn in upper half so they can fall downward into view.
    // Everything else spawns in a full ring around the body.
    final upperOnly = style.particleDrift < 0;

    return List.generate(style.particleCount, (i) {
      final angle = upperOnly
          ? -math.pi + _rng.nextDouble() * math.pi       // upper semicircle
          : _rng.nextDouble() * 2 * math.pi;             // full ring
      final radius = widget.mascotSize * (0.22 + _rng.nextDouble() * 0.18);

      return _ParticleData(
        baseX:        cx + math.cos(angle) * radius,
        baseY:        cy + math.sin(angle) * radius,
        phase:        i / style.particleCount,
        size:         style.particleSize * (0.7 + _rng.nextDouble() * 0.6),
        driftY:       style.particleDrift * widget.mascotSize *
                      (0.5 + _rng.nextDouble() * 0.8),
        wobbleX:      style.particleWobble * (_rng.nextDouble() * 2 - 1),
        wobblePeriod: 1.3 + _rng.nextDouble() * 2.4,
        shape:        style.particleShape,
      );
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Aura canvas overflows the mascot bounds by expand px on every side
    final expand   = widget.mascotSize * 0.32;
    final auraSize = widget.mascotSize + expand * 2;

    return SizedBox(
      width:  widget.mascotSize,
      height: widget.mascotSize,
      child: AnimatedBuilder(
        animation: _ctrl,
        // child is the mascot — passed through unchanged, never rebuilt by ctrl.
        // This keeps the Rive widget hot and untouched every frame.
        child: widget.child,
        builder: (context, mascotChild) {
          // Compute all time-based values once per frame
          final elapsed = _elapsed;
          final style   = _computeStyle(elapsed);
          final t       = _ctrl.value;
          final burst   = _computeBurst(elapsed);
          final labelA  = _computeLabelAlpha(elapsed);
          final labelTop = _computeLabelTop(elapsed);

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // ── 1. Aura glow (behind mascot) ─────────────────────────────
              // IgnorePointer: never captures taps
              Positioned(
                left: -expand,
                top:  -expand,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: Size(auraSize, auraSize),
                    painter: _AuraPainter(style: style, t: t),
                  ),
                ),
              ),

              // ── 2. Mascot ─────────────────────────────────────────────────
              // NOT wrapped in IgnorePointer — all taps pass through normally.
              Positioned.fill(child: mascotChild!),

              // ── 3. Burst + particles (in front of mascot) ─────────────────
              // IgnorePointer: never captures taps
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _FxFrontPainter(
                      particles:     _particles,
                      style:         style,
                      t:             t,
                      burstProgress: burst,
                    ),
                  ),
                ),
              ),

              // ── 4. Mood emoji — floats up, fades in/out on mood change ────
              // IgnorePointer: decorative only
              if (labelA > 0.01)
                Positioned(
                  left:  0,
                  right: 0,
                  top:   labelTop,
                  child: IgnorePointer(
                    child: Center(
                      child: Opacity(
                        opacity: labelA.clamp(0.0, 1.0),
                        child: Text(
                          style.emoji,
                          style: const TextStyle(fontSize: 56, height: 1.0),
                        ),
                      ),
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
