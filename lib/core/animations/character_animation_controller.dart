import 'dart:async';
import 'dart:math';

// Hide flutter's Factory<T> to avoid ambiguity with Rive's Factory class.
import 'package:flutter/foundation.dart' hide Factory;
import 'package:rive/rive.dart' hide Animation;

/// Controls Orson's idle-peek companion behaviour on the drawing screen.
///
/// Lifecycle:
///   1. Create in `initState`.
///   2. Call `startIdleTracking()` once.
///   3. Wire every user interaction event to `onUserInteraction()`.
///   4. Pass the controller to `OrsonPeekOverlay` which calls `attach(vmi)`
///      once Rive has finished loading.
///   5. Call `dispose()` in the screen's `dispose()`.
///
/// Animation sequence when idle threshold is reached:
///   isVisible = true → slide-in overlay
///   → safeTrigger(anim_wave)
///   → 1.6 s → safeTrigger(anim_breathLOOP)
///   → random 3–6 s → safeTrigger(Blink)  [repeats while visible]
///   → 3.0 s visibility timer → hide → cooldown 10–15 s → restart idle timer
class CharacterAnimationController extends ChangeNotifier {
  static final Random _rng = Random();

  // ── Timing constants ────────────────────────────────────────────────────────
  static const int _idleMinMs = 3000;
  static const int _idleRangeMs = 1000; // 3–4 s
  static const int _visibilityMs = 4800; // stay visible 4.8 s
  static const int _waveDelayMs = 0; // fire wave immediately on appear
  static const int _breathDelayMs = 1600; // switch to breathe 1.6 s after wave
  static const int _blinkMinMs = 3000;
  static const int _blinkRangeMs = 3000; // blink every 3–6 s
  static const int _cooldownMinMs = 5000;
  static const int _cooldownRangeMs = 3000; // cooldown 5–8 s
  static const int _guardWindowMs = 700; // how long _triggersReady stays false

  // ── Rive trigger references (set by attach()) ───────────────────────────────
  ViewModelInstanceTrigger? _waveTrigger;
  ViewModelInstanceTrigger? _breathTrigger;
  ViewModelInstanceTrigger? _blinkTrigger;
  ViewModelInstanceTrigger? _idleTrigger;
  ViewModelInstanceEnum? _faceEmotion;

  // ── Public state (read by the overlay) ─────────────────────────────────────
  bool get isVisible => _isVisible;
  bool _isVisible = false;

  // ── Internal state ──────────────────────────────────────────────────────────
  bool _triggersReady = false;
  bool _isCoolingDown = false;
  bool _disposed = false;

  Timer? _idleTimer;
  Timer? _visibilityTimer;
  Timer? _blinkTimer;
  Timer? _cooldownTimer;
  Timer? _guardResetTimer;
  Timer? _waveTimer;
  Timer? _breathTimer;
  Timer? _firstBlinkTimer;

  // ── FileLoader (owned here, shared with the overlay) ───────────────────────
  final FileLoader fileLoader = FileLoader.fromAsset(
    'assets/mascots.riv',
    riveFactory: Factory.rive,
  );

  // ───────────────────────────────────────────────────────────────────────────
  // Public API
  // ───────────────────────────────────────────────────────────────────────────

  /// Attach Rive ViewModel triggers. Called by the overlay's `onLoaded`.
  void attach(ViewModelInstance vmi) {
    _waveTrigger = vmi.trigger('anim_wave');
    _breathTrigger = vmi.trigger('anim_breathLOOP');
    _blinkTrigger = vmi.trigger('Blink');
    _idleTrigger = vmi.trigger('anim_idle');
    _faceEmotion = vmi.enumerator('FaceEmotion');

    // Keep the character looking happy while on the draw screen.
    _faceEmotion?.value = 'Happy';

    _triggersReady = true;
    debugPrint('🎮 CharacterController: Rive triggers attached');
  }

  /// Start tracking idle time. Call once from `initState`.
  void startIdleTracking() {
    if (_disposed) return;
    _scheduleIdleTimer();
  }

  /// Call on ANY user interaction (touch start, touch update, hand drawing).
  void onUserInteraction() {
    if (_disposed) return;

    // Cancel all pending timers.
    _cancelAllTimers();

    // Immediately hide the character if it is visible.
    if (_isVisible) {
      _isVisible = false;
      notifyListeners();
    }

    // Reset guard — allow triggers again after hide.
    _triggersReady = true;

    // Start cooldown to prevent immediate re-appearance.
    _startCooldown();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelAllTimers();
    fileLoader.dispose();
    super.dispose();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Idle timer
  // ───────────────────────────────────────────────────────────────────────────

  void _scheduleIdleTimer() {
    if (_disposed || _isCoolingDown) return;

    final delayMs = _idleMinMs + _rng.nextInt(_idleRangeMs);
    _idleTimer = Timer(Duration(milliseconds: delayMs), _onIdleElapsed);
    debugPrint('⏱️ CharacterController: idle timer set for ${delayMs}ms');
  }

  void _onIdleElapsed() {
    if (_disposed || _isVisible) return;

    _isVisible = true;
    notifyListeners();
    debugPrint('👀 CharacterController: character appearing');

    final playWaveFirst = _rng.nextDouble() < 0.70;

    // 1. Choose between wave-first (70%) and direct breathing (30%).
    if (playWaveFirst) {
      _waveTimer = Timer(const Duration(milliseconds: _waveDelayMs), () {
        _safeTrigger(_waveTrigger, label: 'anim_wave');
      });

      // 2. Switch to breath loop after ~1.6 s.
      _breathTimer = Timer(const Duration(milliseconds: _breathDelayMs), () {
        _safeTrigger(_breathTrigger, label: 'anim_breathLOOP');
      });
    } else {
      _breathTimer = Timer(Duration.zero, () {
        _safeTrigger(_breathTrigger, label: 'anim_breathLOOP');
      });
      debugPrint('🎭 CharacterController: skipped wave, breathing directly');
    }

    // 3. Guarantee at least one blink while visible.
    _firstBlinkTimer = Timer(const Duration(milliseconds: 2400), () {
      if (!_disposed && _isVisible) {
        _safeTrigger(_blinkTrigger, label: 'Blink');
      }
    });

    // 4. Keep random blink loop for natural behavior.
    _scheduleBlink();

    // 5. Auto-hide after the visibility window.
    _visibilityTimer = Timer(
      const Duration(milliseconds: _visibilityMs),
      _hideCharacter,
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Blink loop
  // ───────────────────────────────────────────────────────────────────────────

  void _scheduleBlink() {
    if (_disposed || !_isVisible) return;

    final delayMs = _blinkMinMs + _rng.nextInt(_blinkRangeMs);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!_disposed && _isVisible) {
        _safeTrigger(_blinkTrigger, label: 'Blink');
        _scheduleBlink(); // reschedule
      }
    });
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Hide + cooldown
  // ───────────────────────────────────────────────────────────────────────────

  void _hideCharacter() {
    if (_disposed) return;

    _blinkTimer?.cancel();
    _blinkTimer = null;

    // Return to idle inside Rive before sliding out.
    _safeTrigger(_idleTrigger, label: 'anim_idle');

    _isVisible = false;
    notifyListeners();
    debugPrint('👋 CharacterController: character hiding');

    _startCooldown();
  }

  void _startCooldown() {
    if (_disposed) return;
    _isCoolingDown = true;
    _cooldownTimer?.cancel();

    final delayMs = _cooldownMinMs + _rng.nextInt(_cooldownRangeMs);
    _cooldownTimer = Timer(Duration(milliseconds: delayMs), () {
      if (_disposed) return;
      _isCoolingDown = false;
      debugPrint('✅ CharacterController: cooldown done, restarting idle');
      _scheduleIdleTimer();
    });
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Trigger safety guard
  // ───────────────────────────────────────────────────────────────────────────

  /// Fires a Rive trigger safely.
  ///
  /// - Skips if `_triggersReady` is false (previous trigger still in flight).
  /// - Locks `_triggersReady` for [_guardWindowMs] ms after firing so the
  ///   next trigger cannot overlap.
  void _safeTrigger(ViewModelInstanceTrigger? trigger, {String? label}) {
    if (!_triggersReady || trigger == null || _disposed) {
      debugPrint(
        '🚫 CharacterController: trigger skipped ($label) '
        'ready=$_triggersReady attached=${trigger != null}',
      );
      return;
    }

    _triggersReady = false;
    trigger.trigger();
    debugPrint('🎬 CharacterController: fired $label');

    _guardResetTimer?.cancel();
    _guardResetTimer = Timer(
      const Duration(milliseconds: _guardWindowMs),
      () => _triggersReady = true,
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Internal helpers
  // ───────────────────────────────────────────────────────────────────────────

  void _cancelAllTimers() {
    _idleTimer?.cancel();
    _visibilityTimer?.cancel();
    _blinkTimer?.cancel();
    _firstBlinkTimer?.cancel();
    _cooldownTimer?.cancel();
    _guardResetTimer?.cancel();
    _waveTimer?.cancel();
    _breathTimer?.cancel();
    _idleTimer = null;
    _visibilityTimer = null;
    _blinkTimer = null;
    _firstBlinkTimer = null;
    _cooldownTimer = null;
    _guardResetTimer = null;
    _waveTimer = null;
    _breathTimer = null;
  }
}
