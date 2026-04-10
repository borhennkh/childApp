import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:rive/rive.dart' hide Animation;

import '../../core/services/sound_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TriggerSource — why an animation was triggered.
// Passed to the sound handler so future audio logic can respond differently
// (e.g. louder on tap, quieter on idle, silent during system events).
// ─────────────────────────────────────────────────────────────────────────────

enum TriggerSource { tap, inactivity, idle, system }

// ─────────────────────────────────────────────────────────────────────────────
// _MascotSfx — one value per animation, owns the sound file name.
//
// Co-located here so the trigger → sound mapping never drifts out of sync
// with the animation system. Add asset files to lib/assets/sounds/ and
// each animation starts playing its sound with zero code changes.
// ─────────────────────────────────────────────────────────────────────────────

// Sounds that are intentionally silent (ambient/loop or too frequent).
// blink    → fires every 3–6 s passively; a sound would feel unnatural.
// breathLoop → ambient loop; continuous audio would compete with SFX.
// walkFront  → loop animation; same reasoning as breathLoop.
enum _MascotSfx {
  wave, happy, sadLight, sadHeavy, angry, scared, cookie;

  // happy has 3 variants — callers use [happyFileName] instead of [fileName].
  String get fileName => switch (this) {
    _MascotSfx.wave      => 'mascot/wave.wav',
    _MascotSfx.happy     => 'mascot/happy_1.wav', // fallback only
    _MascotSfx.sadLight  => 'mascot/sad_light.wav',
    _MascotSfx.sadHeavy  => 'mascot/sad_heavy.wav',
    _MascotSfx.angry     => 'mascot/angry.wav',
    _MascotSfx.scared    => 'mascot/scared.wav',
    _MascotSfx.cookie    => 'mascot/reward_crunch.wav',
  };

  static String happyFileName(int index) =>
      'mascot/happy_${(index % 3) + 1}.wav';
}

// ─────────────────────────────────────────────────────────────────────────────
// Enums
// ─────────────────────────────────────────────────────────────────────────────

enum Mood { happy, neutral, bored, annoyed }

// ─────────────────────────────────────────────────────────────────────────────
// _AnimStep  — trigger + duration + face + source, all in one record.
// ─────────────────────────────────────────────────────────────────────────────

typedef _AnimStep = ({
  ViewModelInstanceTrigger? trigger,
  int ms,
  String face,
  TriggerSource source,
});

// ─────────────────────────────────────────────────────────────────────────────
// MascotController
// ─────────────────────────────────────────────────────────────────────────────

class MascotController {
  // ── Rive trigger handles ──────────────────────────────────────────────────

  // ── Character selection ───────────────────────────────────────────────────

  ViewModelInstanceEnum? _character;

  // Stored before Rive loads; applied in onRiveLoaded.
  String _pendingCharacter = 'orson';

  /// Switch the displayed character ('orson' or 'merv').
  /// Safe to call before or after Rive has loaded.
  void setCharacter(String character) {
    _pendingCharacter = character;
    _character?.value = character == 'orson' ? 'Orson' : 'Merv';
  }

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

  // Built once after Rive loads. Maps trigger reference → its _MascotSfx.
  // O(1) lookup at every _play() / _maybeBlink() call — no string matching.
  final Map<ViewModelInstanceTrigger, _MascotSfx> _sfxMap = {};

  // ── State ─────────────────────────────────────────────────────────────────

  Mood _mood = Mood.happy;

  bool _isReady     = false;
  bool _isAnimating = false;
  bool _disposed    = false;
  bool _paused      = false;

  // ── Interaction tracking ──────────────────────────────────────────────────

  int      _tapCount        = 0;
  DateTime _lastTapTime     = DateTime.now();
  DateTime _lastInteraction = DateTime.now();

  // ── Blink tracking ────────────────────────────────────────────────────────

  DateTime _lastBlink     = DateTime.now();
  int      _nextBlinkSecs = 3;

  // ── Sound state ───────────────────────────────────────────────────────────

  // Cycles 0 → 1 → 2 → 0 … to pick happy_1 / happy_2 / happy_3 in order.
  int _happyIndex = 0;

  // Per-type cooldowns: happy=1500ms, wave=2000ms, everything else=800ms.
  DateTime _lastHappySound = DateTime(0);
  DateTime _lastWaveSound  = DateTime(0);
  DateTime _lastOtherSound = DateTime(0);

  // ── Mood notifier (drives VFX layer) ─────────────────────────────────────

  final ValueNotifier<Mood> moodNotifier = ValueNotifier(Mood.happy);

  // ── Brain timer ───────────────────────────────────────────────────────────

  Timer?            _brainTimer;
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
    _character   = vmi.enumerator('CharacterSelect');

    // Apply any character set before Rive finished loading.
    if (_character != null) {
      _character!.value = _pendingCharacter == 'orson' ? 'Orson' : 'Merv';
    }

    // Build the trigger → sfx map once.
    // blink / breathLoop / walkFront are intentionally omitted (silent).
    _sfxMap.addAll({
      if (_wave       != null) _wave!:       _MascotSfx.wave,
      if (_happy      != null) _happy!:      _MascotSfx.happy,
      if (_sad        != null) _sad!:        _MascotSfx.sadLight,
      if (_sadIntense != null) _sadIntense!: _MascotSfx.sadHeavy,
      if (_angry      != null) _angry!:      _MascotSfx.angry,
      if (_scared     != null) _scared!:     _MascotSfx.scared,
      if (_cookie     != null) _cookie!:     _MascotSfx.cookie,
    });

    _syncFace();
    _isReady = true;

    Future.delayed(const Duration(milliseconds: 100), _runIntro);
  }

  void onTap() {
    if (!_isReady || _disposed) return;

    final now = DateTime.now();
    final msSinceLastTap           = now.difference(_lastTapTime).inMilliseconds;
    final secsSinceLastInteraction = now.difference(_lastInteraction).inSeconds;

    _lastInteraction = now;
    _lastTapTime     = now;

    _tapCount = msSinceLastTap < 3000 ? _tapCount + 1 : 1;

    // Rapid taps → annoyed
    if (_tapCount > 5) {
      _tapCount = 0;
      _setMood(Mood.annoyed);
      _play(trigger: _angry, ms: 2000, face: 'Angry', source: TriggerSource.tap);
      return;
    }

    // First tap after long silence: startled → delighted
    if (secsSinceLastInteraction >= 8) {
      _setMood(Mood.happy);
      _playChain([
        (trigger: _scared, ms: 1500, face: 'Neutral', source: TriggerSource.tap),
        (trigger: _happy,  ms: 1500, face: 'Happy',   source: TriggerSource.tap),
      ]);
      return;
    }

    // Mood-gated responses
    switch (_mood) {
      case Mood.happy:
      case Mood.neutral:
        _tapHappy();
      case Mood.bored:
        _tapBored();
      case Mood.annoyed:
        _play(trigger: _angry, ms: 2000, face: 'Angry', source: TriggerSource.tap);
    }
  }

  /// Call when the app goes to background — stops timer and audio.
  void pause() {
    _paused = true;
    _brainTimer?.cancel();
    _brainTimer = null;
    SoundService.instance.stopSfx();
  }

  /// Call when the app returns to foreground — resets interaction clock and
  /// restarts the brain loop so the mascot doesn't immediately act as if the
  /// user has been inactive for however long the app was backgrounded.
  void resume() {
    if (!_isReady || _disposed) return;
    _paused          = false;
    _lastInteraction = DateTime.now();
    _lastBlink       = DateTime.now();
    _scheduleBrainTick();
  }

  void dispose() {
    _disposed = true;
    _brainTimer?.cancel();
    moodNotifier.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tap helpers
  // ─────────────────────────────────────────────────────────────────────────

  void _tapHappy() {
    if (_rng.nextInt(100) < 15) {
      _playChain([
        (trigger: _cookie, ms: 3000, face: 'Happy', source: TriggerSource.tap),
        (trigger: _happy,  ms: 1500, face: 'Happy', source: TriggerSource.tap),
      ]);
      return;
    }

    _rng.nextBool()
        ? _play(trigger: _happy, ms: 1500, face: 'Happy', source: TriggerSource.tap)
        : _play(trigger: _wave,  ms: 2500, face: 'Happy', source: TriggerSource.tap);
  }

  void _tapBored() {
    _play(trigger: _sad, ms: 2000, face: 'Sad', source: TriggerSource.tap);
    if (_rng.nextBool()) _setMood(Mood.neutral);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Intro sequence
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _runIntro() async {
    if (_disposed) return;
    await _play(trigger: _wave, ms: 2500, face: 'Happy', source: TriggerSource.system);
    if (!_disposed) _idle?.trigger();
    _scheduleBrainTick();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Brain loop  (self-scheduling, 4–7 s random interval)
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
  // ─────────────────────────────────────────────────────────────────────────

  void _handleAttention(int secs) {
    if (secs >= 18) {
      _setMood(Mood.bored);
      _play(trigger: _sadIntense, ms: 2500, face: 'Sad',   source: TriggerSource.inactivity);
    } else if (secs >= 12) {
      _play(trigger: _sad,        ms: 2000, face: 'Sad',   source: TriggerSource.inactivity);
    } else {
      _play(trigger: _wave,       ms: 2500, face: 'Happy', source: TriggerSource.inactivity);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Idle behavior
  // ─────────────────────────────────────────────────────────────────────────

  void _handleIdle() {
    final roll = _rng.nextInt(10);

    switch (_mood) {
      case Mood.happy:
        if (roll < 4) {
          _play(trigger: _happy, ms: 1500, face: 'Happy', source: TriggerSource.idle);
        } else if (roll < 7) {
          _play(trigger: _wave,  ms: 2500, face: 'Happy', source: TriggerSource.idle);
        }

      case Mood.neutral:
        if (roll < 4) {
          _play(trigger: _breathLoop, ms: 3000, face: 'Neutral', source: TriggerSource.idle);
        }

      case Mood.bored:
        roll < 5
            ? _play(trigger: _sad,       ms: 2000, face: 'Sad', source: TriggerSource.idle)
            : _play(trigger: _walkFront, ms: 2000, face: 'Sad', source: TriggerSource.idle);

      case Mood.annoyed:
        _setMood(Mood.neutral);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Blink
  // ─────────────────────────────────────────────────────────────────────────

  void _maybeBlink() {
    final elapsed = DateTime.now().difference(_lastBlink).inSeconds;
    if (elapsed >= _nextBlinkSecs) {
      _blink?.trigger(); // intentionally silent — no _handleSound call
      _lastBlink     = DateTime.now();
      _nextBlinkSecs = 3 + _rng.nextInt(3);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Animation control
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _play({
    required ViewModelInstanceTrigger? trigger,
    required int ms,
    required String face,
    required TriggerSource source,
  }) async {
    if (_isAnimating || trigger == null || _disposed || _paused) return;
    _isAnimating = true;
    _faceEmotion?.value = face;
    trigger.trigger();
    _handleSound(source, _sfxMap[trigger]);
    await Future.delayed(Duration(milliseconds: ms));
    _isAnimating = false;
    if (!_disposed) _syncFace();
  }

  Future<void> _playChain(List<_AnimStep> steps) async {
    if (_isAnimating || _disposed || _paused) return;
    _isAnimating = true;
    for (final step in steps) {
      if (_disposed || _paused) break;
      _faceEmotion?.value = step.face;
      step.trigger?.trigger();
      if (step.trigger != null) {
        _handleSound(step.source, _sfxMap[step.trigger!]);
      }
      await Future.delayed(Duration(milliseconds: step.ms));
    }
    _isAnimating = false;
    if (!_disposed) _syncFace();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Sound handler
  //
  // Called for every animation trigger with its context (source) and identity
  // (sfx). Routes to SoundService — silently no-ops if the asset file does
  // not exist yet (SoundService already catches the error internally).
  // ─────────────────────────────────────────────────────────────────────────

  void _handleSound(TriggerSource source, _MascotSfx? sfx) {
    if (sfx == null || _paused || _disposed) return;

    final now = DateTime.now();
    final String fileName;

    if (sfx == _MascotSfx.happy) {
      // Per-type cooldown: 1500ms
      if (now.difference(_lastHappySound).inMilliseconds < 1500) return;
      fileName = _MascotSfx.happyFileName(_happyIndex);
      _happyIndex = (_happyIndex + 1) % 3;
      _lastHappySound = now;
    } else if (sfx == _MascotSfx.wave) {
      // Per-type cooldown: 2000ms
      if (now.difference(_lastWaveSound).inMilliseconds < 2000) return;
      fileName = sfx.fileName;
      _lastWaveSound = now;
    } else {
      // All other sounds: 800ms cooldown
      if (now.difference(_lastOtherSound).inMilliseconds < 800) return;
      fileName = sfx.fileName;
      _lastOtherSound = now;
    }

    SoundService.instance.playSfx(fileName);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Mood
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
