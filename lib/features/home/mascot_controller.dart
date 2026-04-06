import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:rive/rive.dart' hide Animation;

// ─────────────────────────────────────────────────────────────────────────────
// Enums
// ─────────────────────────────────────────────────────────────────────────────

enum Mood { happy, neutral, bored, annoyed }

// ─────────────────────────────────────────────────────────────────────────────
// _AnimStep  — bundles a trigger with its matching face expression.
// Face + animation are always fired together so they never contradict.
// ─────────────────────────────────────────────────────────────────────────────

typedef _AnimStep = ({ViewModelInstanceTrigger? trigger, int ms, String face});

// ─────────────────────────────────────────────────────────────────────────────
// MascotController
// ─────────────────────────────────────────────────────────────────────────────

class MascotController {
  // ── Rive trigger handles ──────────────────────────────────────────────────

  ViewModelInstanceTrigger? _wave;
  ViewModelInstanceTrigger? _happy;
  ViewModelInstanceTrigger? _sad;
  ViewModelInstanceTrigger? _sadIntense;
  ViewModelInstanceTrigger? _angry;
  ViewModelInstanceTrigger? _scared;
  ViewModelInstanceTrigger? _walkFront;
  ViewModelInstanceTrigger? _breathLoop;
  ViewModelInstanceTrigger? _cookie;
  ViewModelInstanceTrigger? _idle;
  ViewModelInstanceTrigger? _blink;
  ViewModelInstanceEnum? _faceEmotion;

  // ── State ─────────────────────────────────────────────────────────────────

  Mood _mood = Mood.happy;

  bool _isReady    = false;
  bool _isAnimating = false;
  bool _disposed   = false;

  // ── Interaction tracking ──────────────────────────────────────────────────

  int      _tapCount           = 0;
  DateTime _lastTapTime        = DateTime.now();
  DateTime _lastInteraction    = DateTime.now();

  // ── Blink tracking ────────────────────────────────────────────────────────

  DateTime _lastBlink     = DateTime.now();
  int      _nextBlinkSecs = 3;

  // ── Mood notifier (public — drives MoodOrb + MascotAura) ─────────────────

  final ValueNotifier<Mood> moodNotifier = ValueNotifier(Mood.happy);

  // ── Single brain timer ────────────────────────────────────────────────────

  Timer?           _brainTimer;
  final math.Random _rng = math.Random();

  // ─────────────────────────────────────────────────────────────────────────
  // Public API
  // ─────────────────────────────────────────────────────────────────────────

  void onRiveLoaded(RiveLoaded state) {
    final vmi = state.viewModelInstance;
    if (vmi == null) {
      debugPrint('MascotController: no ViewModelInstance');
      return;
    }

    _wave        = vmi.trigger('anim_wave');
    _happy       = vmi.trigger('anim_happy');
    _sad         = vmi.trigger('anim_sad');
    _sadIntense  = vmi.trigger('anim_sadIntense');
    _angry       = vmi.trigger('anim_angry');
    _scared      = vmi.trigger('anim_scared');
    _walkFront   = vmi.trigger('anim_walk_front');
    _breathLoop  = vmi.trigger('anim_breathLOOP');
    _cookie      = vmi.trigger('anim_cookie');
    _idle        = vmi.trigger('anim_idle');
    _blink       = vmi.trigger('Blink');
    _faceEmotion = vmi.enumerator('FaceEmotion');

    _syncFace(); // apply initial happy face
    _isReady = true;

    Future.delayed(const Duration(milliseconds: 100), _runIntro);
  }

  void onTap() {
    if (!_isReady || _disposed) return;

    final now = DateTime.now();
    final msSinceLastTap          = now.difference(_lastTapTime).inMilliseconds;
    final secsSinceLastInteraction = now.difference(_lastInteraction).inSeconds;

    _lastInteraction = now;
    _lastTapTime     = now;

    // Rapid-tap tracking — reset counter if gap > 3 s
    _tapCount = msSinceLastTap < 3000 ? _tapCount + 1 : 1;

    // ── Rapid taps: always angry, regardless of mood ──────────────────────
    if (_tapCount > 5) {
      _tapCount = 0;
      _setMood(Mood.annoyed);
      _play(trigger: _angry, ms: 2000, face: 'Angry');
      return;
    }

    // ── First tap after long silence: startled → delighted ───────────────
    if (secsSinceLastInteraction >= 8) {
      _setMood(Mood.happy);
      _playChain([
        (trigger: _scared, ms: 1500, face: 'Neutral'),
        (trigger: _happy,  ms: 1500, face: 'Happy'),
      ]);
      return;
    }

    // ── Mood-gated responses ──────────────────────────────────────────────
    switch (_mood) {
      case Mood.happy:
      case Mood.neutral:
        _tapHappy();

      case Mood.bored:
        _tapBored();

      case Mood.annoyed:
        // Already annoyed — another tap makes it worse
        _play(trigger: _angry, ms: 2000, face: 'Angry');
    }
  }

  void dispose() {
    _disposed = true;
    _brainTimer?.cancel();
    moodNotifier.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tap helpers  (mood-aware, face always matches animation)
  // ─────────────────────────────────────────────────────────────────────────

  void _tapHappy() {
    // ~15 % cookie treat — only makes sense when mascot is in a good mood
    if (_rng.nextInt(100) < 15) {
      _playChain([
        (trigger: _cookie, ms: 3000, face: 'Happy'),
        (trigger: _happy,  ms: 1500, face: 'Happy'),
      ]);
      return;
    }

    _rng.nextBool()
        ? _play(trigger: _happy, ms: 1500, face: 'Happy')
        : _play(trigger: _wave,  ms: 2500, face: 'Happy');
  }

  void _tapBored() {
    // Interacting with a bored mascot nudges mood up slightly
    _play(trigger: _sad, ms: 2000, face: 'Sad');
    if (_rng.nextBool()) _setMood(Mood.neutral); // 50 % chance to cheer up
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Intro sequence
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _runIntro() async {
    if (_disposed) return;
    await _play(trigger: _wave, ms: 2500, face: 'Happy');
    if (!_disposed) _idle?.trigger();
    _scheduleBrainTick();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Brain loop  (self-scheduling, 4–7 s random interval)
  // Handles idle behavior + attention check + blink — all in one timer.
  // ─────────────────────────────────────────────────────────────────────────

  void _scheduleBrainTick() {
    if (_disposed) return;
    final ms = 4000 + _rng.nextInt(3001);
    _brainTimer = Timer(Duration(milliseconds: ms), _brainTick);
  }

  void _brainTick() {
    if (_disposed) return;

    _maybeBlink();

    if (!_isAnimating) {
      final inactiveSecs = DateTime.now().difference(_lastInteraction).inSeconds;
      if (inactiveSecs >= 8) {
        _handleAttention(inactiveSecs);
      } else {
        _handleIdle();
      }
    }

    _scheduleBrainTick();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Attention system
  // Face escalates with inactivity duration — always emotionally consistent.
  // ─────────────────────────────────────────────────────────────────────────

  void _handleAttention(int secs) {
    if (secs >= 18) {
      _setMood(Mood.bored);
      _play(trigger: _sadIntense, ms: 2500, face: 'Sad');
    } else if (secs >= 12) {
      _play(trigger: _sad, ms: 2000, face: 'Sad');
    } else {
      // 8–11 s: friendly nudge
      _play(trigger: _wave, ms: 2500, face: 'Happy');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Idle behavior
  // Mood determines both which animation AND which face plays.
  // After the animation, face restores to the mood baseline via _play().
  // ─────────────────────────────────────────────────────────────────────────

  void _handleIdle() {
    final roll = _rng.nextInt(10);

    switch (_mood) {
      case Mood.happy:
        // happy(40 %), wave(30 %), stay idle(30 %)
        if (roll < 4) {
          _play(trigger: _happy, ms: 1500, face: 'Happy');
        } else if (roll < 7) {
          _play(trigger: _wave, ms: 2500, face: 'Happy');
        }

      case Mood.neutral:
        // breathLoop(40 %), stay idle(60 %)
        if (roll < 4) _play(trigger: _breathLoop, ms: 3000, face: 'Neutral');

      case Mood.bored:
        // sad(50 %), walk(50 %) — face always Sad
        roll < 5
            ? _play(trigger: _sad,       ms: 2000, face: 'Sad')
            : _play(trigger: _walkFront, ms: 2000, face: 'Sad');

      case Mood.annoyed:
        // Cool down naturally after a beat — no animation needed
        _setMood(Mood.neutral);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Blink  (lightweight, bypasses _isAnimating lock — it's just eyelids)
  // ─────────────────────────────────────────────────────────────────────────

  void _maybeBlink() {
    final elapsed = DateTime.now().difference(_lastBlink).inSeconds;
    if (elapsed >= _nextBlinkSecs) {
      _blink?.trigger();
      _lastBlink     = DateTime.now();
      _nextBlinkSecs = 3 + _rng.nextInt(3); // 3–5 s
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Animation control
  //
  // _play()      — single animation. Sets face before trigger, restores after.
  // _playChain() — sequence of steps, each with its own face.
  //
  // Both are no-ops if already animating, preventing overlaps.
  // Face always restores to mood baseline when the sequence ends.
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _play({
    required ViewModelInstanceTrigger? trigger,
    required int ms,
    required String face,
  }) async {
    if (_isAnimating || trigger == null || _disposed) return;
    _isAnimating = true;
    _faceEmotion?.value = face;
    trigger.trigger();
    await Future.delayed(Duration(milliseconds: ms));
    _syncFace(); // restore mood-based face after animation
    _isAnimating = false;
  }

  Future<void> _playChain(List<_AnimStep> steps) async {
    if (_isAnimating || _disposed) return;
    _isAnimating = true;
    for (final step in steps) {
      if (_disposed) break;
      _faceEmotion?.value = step.face;
      step.trigger?.trigger();
      await Future.delayed(Duration(milliseconds: step.ms));
    }
    _syncFace(); // restore mood-based face after chain
    _isAnimating = false;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Mood → FaceEmotion  (baseline, restored after every animation)
  // ─────────────────────────────────────────────────────────────────────────

  void _setMood(Mood mood) {
    _mood = mood;
    moodNotifier.value = mood;
    _syncFace();
  }

  void _syncFace() {
    _faceEmotion?.value = switch (_mood) {
      Mood.happy   => 'Happy',
      Mood.neutral => 'Neutral',
      Mood.bored   => 'Sad',
      Mood.annoyed => 'Angry',
    };
  }
}
