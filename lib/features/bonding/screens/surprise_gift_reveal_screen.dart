// /gift/:id — full-screen surprise gift reveal with bow-untie animation,
// confetti burst on open, voice note display, and a friendly CTA.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';
import '../widgets/bond_design.dart';

class SurpriseGiftRevealScreen extends StatefulWidget {
  const SurpriseGiftRevealScreen({super.key, required this.gift});
  final SurpriseGift gift;

  @override
  State<SurpriseGiftRevealScreen> createState() =>
      _SurpriseGiftRevealScreenState();
}

class _SurpriseGiftRevealScreenState extends State<SurpriseGiftRevealScreen>
    with TickerProviderStateMixin {
  late final AnimationController _idleCtrl;       // box wobble while closed
  late final AnimationController _revealCtrl;     // burst on open
  late final AnimationController _confettiCtrl;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _revealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void dispose() {
    _idleCtrl.dispose();
    _revealCtrl.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_opened) {
      Navigator.of(context).pop();
      return;
    }
    HapticFeedback.heavyImpact();
    final repo = context.read<BondingRepository>();
    setState(() => _opened = true);
    _idleCtrl.stop();
    _revealCtrl.forward();
    _confettiCtrl.forward();
    await repo.markGiftSeen(widget.gift.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5CF),
      body: Stack(
        children: [
          // Background gradient overlay
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.1,
                  colors: [
                    Color(0xFFFFE5B4),
                    Color(0xFFFFCB73),
                  ],
                ),
              ),
            ),
          ),
          // Confetti (only after open)
          if (_opened)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _confettiCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _ConfettiPainter(progress: _confettiCtrl.value),
                ),
              ),
            ),
          // Close button top-left
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: Material(
              color: Colors.white.withOpacity(0.30),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).maybePop(),
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.close_rounded,
                      color: BondPalette.amberDark, size: 20),
                ),
              ),
            ),
          ),
          // Content
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _opened ? _revealCtrl : _idleCtrl,
                    builder: (_, __) {
                      final wobble = _opened
                          ? 0.0
                          : (_idleCtrl.value - 0.5) * 0.06;
                      final reveal = Curves.elasticOut
                          .transform(_revealCtrl.value.clamp(0.0, 1.0));
                      final scale = _opened ? (0.85 + reveal * 0.35) : 1.0;
                      return Transform.rotate(
                        angle: wobble,
                        child: Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 200,
                            height: 200,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFED8936),
                                  Color(0xFFDD6B20),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(40),
                              boxShadow: [
                                BoxShadow(
                                  color: BondPalette.amberDark
                                      .withOpacity(0.40),
                                  blurRadius: 28,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: Text(
                              _opened ? '🎉' : '🎁',
                              style: const TextStyle(fontSize: 110),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  Text(
                    _opened
                        ? '+${widget.gift.stars} ⭐'
                        : 'A surprise from your grown-up!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: _opened ? 38 : 22,
                      fontWeight: FontWeight.w800,
                      color: BondPalette.textPrimary,
                      height: 1.1,
                    ),
                  ),
                  if (_opened && widget.gift.voiceNote.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.80),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('💌', style: TextStyle(fontSize: 22)),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              '"${widget.gift.voiceNote}"',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontStyle: FontStyle.italic,
                                  color: BondPalette.textPrimary,
                                  height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 40),
                  GestureDetector(
                    onTap: _open,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 36, vertical: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFED8936),
                            Color(0xFFDD6B20),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: BondPalette.amberDark.withOpacity(0.40),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _opened
                                ? Icons.favorite_rounded
                                : Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _opened ? 'Yay!' : 'Tap to open',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress})
      : pieces = List.generate(60, (i) => _Piece(i));
  final double progress;
  final List<_Piece> pieces;

  static const _palette = [
    BondPalette.amber,
    BondPalette.pink,
    BondPalette.purple,
    BondPalette.teal,
    BondPalette.starGold,
    BondPalette.gemBlue,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in pieces) {
      final t = (progress + p.delay).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final opacity =
          (1 - ((t - 0.7).clamp(0.0, 0.3) / 0.3)).clamp(0.0, 1.0);
      final x = p.xStart * size.width +
          (math.sin(t * math.pi * 2) * p.drift);
      final y = -20 + t * (size.height + 40);
      final angle = t * p.spin * math.pi * 2;
      paint.color =
          _palette[p.colourIdx % _palette.length].withOpacity(opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 8, height: 12),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}

class _Piece {
  _Piece(int i)
      : xStart = (_rand.nextDouble() * 0.9 + 0.05),
        delay = -(_rand.nextDouble() * 0.4),
        drift = _rand.nextDouble() * 80 - 40,
        spin = _rand.nextDouble() * 2 - 1,
        colourIdx = _rand.nextInt(6);
  final double xStart;
  final double delay;
  final double drift;
  final double spin;
  final int colourIdx;
  static final _rand = math.Random();
}
