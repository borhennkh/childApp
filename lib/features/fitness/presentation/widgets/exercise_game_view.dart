import 'dart:math' show sin, pi;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/exercise_definition.dart';

/// Tween that produces a single scale pulse: 1.0 → peak → 1.0
/// Uses sin(π·t) so the value rises, peaks at t=0.5, and returns to base.
class _PulseTween extends Tween<double> {
  final double peakDelta;
  _PulseTween(this.peakDelta) : super(begin: 0.0, end: 1.0);

  @override
  double lerp(double t) => 1.0 + sin(pi * t) * peakDelta;
}

/// Game arena widget.
///
/// [isFloating] = true → transparent background, no card, no ground line.
/// Used in the AR overlay layout where the character floats over the camera.
///
/// [isFloating] = false (default) → full dark-card arena with ground line.
class ExerciseGameView extends StatelessWidget {
  final ExerciseGameType gameType;
  final int repCount;
  final bool isIntense;
  final bool isFloating;

  const ExerciseGameView({
    super.key,
    required this.gameType,
    required this.repCount,
    this.isIntense = false,
    this.isFloating = false,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(repCount),
      tween: _PulseTween(isIntense ? 0.040 : 0.022),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeInOut,
      builder: (_, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: isFloating ? _floating() : _card(),
    );
  }

  // ── Floating (AR overlay) — transparent, just the character ───────────────
  Widget _floating() {
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: _GameCharacter(
          gameType: gameType,
          repCount: repCount,
          isIntense: isIntense,
        ),
      ),
    );
  }

  // ── Card (original full arena with gradient + ground line) ────────────────
  Widget _card() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isIntense
              ? [AppTheme.bgDeepest, const Color(0xFF2A1880)]
              : [AppTheme.bgDeepest, AppTheme.bgMid],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isIntense
              ? AppTheme.gradientStart.withValues(alpha: 0.4)
              : AppTheme.white08,
          width: isIntense ? 2.0 : 1.5,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 56,
            left: 40,
            right: 40,
            child: Container(
              height: 1.5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    AppTheme.white25,
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 58,
            child: _GameCharacter(
              gameType: gameType,
              repCount: repCount,
              isIntense: isIntense,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CHARACTER DISPATCHER
// ─────────────────────────────────────────────────────────────────────────────

class _GameCharacter extends StatelessWidget {
  final ExerciseGameType gameType;
  final int repCount;
  final bool isIntense;

  const _GameCharacter({
    required this.gameType,
    required this.repCount,
    required this.isIntense,
  });

  @override
  Widget build(BuildContext context) {
    if (repCount == 0) return _CharacterFace(gameType: gameType);

    return switch (gameType) {
      ExerciseGameType.frogJump =>
        _FrogJumpAnim(repCount: repCount, isIntense: isIntense),
      ExerciseGameType.treasureLift =>
        _TreasureLiftAnim(repCount: repCount, isIntense: isIntense),
      ExerciseGameType.pushEnemy =>
        _PushEnemyAnim(repCount: repCount, isIntense: isIntense),
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FROG JUMP — squash anticipation → arc → landing squash
// ─────────────────────────────────────────────────────────────────────────────

class _FrogJumpAnim extends StatelessWidget {
  final int repCount;
  final bool isIntense;

  const _FrogJumpAnim({required this.repCount, required this.isIntense});

  @override
  Widget build(BuildContext context) {
    final jumpH = isIntense ? 130.0 : 95.0;

    return TweenAnimationBuilder<double>(
      key: ValueKey(repCount),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: isIntense ? 540 : 480),
      curve: Curves.linear, // we drive curve manually below
      builder: (_, t, child) {
        double dy, scaleX, scaleY;

        if (t < 0.13) {
          // ── Anticipation: squash down ──────────────────────────────────
          final a = t / 0.13;
          dy = a * 9;
          scaleY = 1.0 - a * 0.24;
          scaleX = 1.0 + a * 0.18;
        } else if (t < 0.72) {
          // ── Air arc ────────────────────────────────────────────────────
          final a = (t - 0.13) / 0.59;
          dy = 9 * (1.0 - a) - sin(pi * a) * jumpH;
          // stretch vertically on the way up, compress at peak
          scaleY = 1.0 + sin(pi * a) * 0.12;
          scaleX = 1.0 - sin(pi * a) * 0.08;
        } else {
          // ── Landing squash → recover ────────────────────────────────────
          final a = (t - 0.72) / 0.28;
          final squash = sin(pi * a) * 0.20;
          dy = 0;
          scaleY = 1.0 - squash;
          scaleX = 1.0 + squash * 0.85;
        }

        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scaleX: scaleX,
            scaleY: scaleY,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
      child: const _CharacterFace(gameType: ExerciseGameType.frogJump),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TREASURE LIFT — dip anticipation → rise → settle
// ─────────────────────────────────────────────────────────────────────────────

class _TreasureLiftAnim extends StatelessWidget {
  final int repCount;
  final bool isIntense;

  const _TreasureLiftAnim({required this.repCount, required this.isIntense});

  @override
  Widget build(BuildContext context) {
    final liftH = isIntense ? 72.0 : 52.0;

    return TweenAnimationBuilder<double>(
      key: ValueKey(repCount),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: isIntense ? 520 : 460),
      curve: Curves.linear,
      builder: (_, t, child) {
        double dy, scaleY;

        if (t < 0.11) {
          // ── Anticipation: slight dip ────────────────────────────────────
          final a = t / 0.11;
          dy = a * 7;
          scaleY = 1.0 - a * 0.10;
        } else if (t < 0.50) {
          // ── Rise ────────────────────────────────────────────────────────
          final a = (t - 0.11) / 0.39;
          dy = 7 * (1.0 - a) - Curves.easeOut.transform(a) * liftH;
          scaleY = 1.0 + a * 0.06; // slight vertical stretch lifting up
        } else {
          // ── Settle with ease ────────────────────────────────────────────
          final a = (t - 0.50) / 0.50;
          dy = -liftH + Curves.easeIn.transform(a) * liftH;
          scaleY = 1.0 + (1.0 - a) * 0.06;
        }

        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scaleY: scaleY,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
      child: const _CharacterFace(gameType: ExerciseGameType.treasureLift),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PUSH ENEMY — pull-back wind-up → forward damped shake
// ─────────────────────────────────────────────────────────────────────────────

class _PushEnemyAnim extends StatelessWidget {
  final int repCount;
  final bool isIntense;

  const _PushEnemyAnim({required this.repCount, required this.isIntense});

  @override
  Widget build(BuildContext context) {
    final pushAmp = isIntense ? 38.0 : 26.0;

    return TweenAnimationBuilder<double>(
      key: ValueKey(repCount),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: isIntense ? 560 : 490),
      curve: Curves.linear,
      builder: (_, t, child) {
        double dx;

        if (t < 0.12) {
          // ── Wind-up: pull back ─────────────────────────────────────────
          dx = -(t / 0.12) * 16;
        } else {
          // ── Forward push with damped oscillation ──────────────────────
          final a = (t - 0.12) / 0.88;
          // Starts at -16, transitions to oscillating forward
          final base = -16.0 * (1.0 - Curves.easeOut.transform(a.clamp(0, 1)));
          final shake = sin(a * pi * 3.5) * (1.0 - a) * pushAmp;
          dx = base + shake;
        }

        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: const _CharacterFace(gameType: ExerciseGameType.pushEnemy),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CHARACTER FACE
// ─────────────────────────────────────────────────────────────────────────────

class _CharacterFace extends StatelessWidget {
  final ExerciseGameType gameType;
  const _CharacterFace({required this.gameType});

  String get _emoji => switch (gameType) {
        ExerciseGameType.frogJump    => '🐸',
        ExerciseGameType.treasureLift => '📦',
        ExerciseGameType.pushEnemy   => '👾',
      };

  @override
  Widget build(BuildContext context) {
    return Text(_emoji, style: const TextStyle(fontSize: 96));
  }
}
