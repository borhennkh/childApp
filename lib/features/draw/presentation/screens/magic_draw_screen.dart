import 'dart:async';
import 'dart:convert';
import 'dart:math' show Random, cos, max, min, pi, sin;
import 'dart:ui' show ImageFilter, PictureRecorder, ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/services/daily_progress_service.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/services/story_ai_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/animations/character_animation_controller.dart';
import '../../../../core/widgets/orson_peek_overlay.dart';
import '../../../../core/services/auth_service.dart';
import '../../../fitness/presentation/screens/sport_intro_screen.dart';
import 'package:provider/provider.dart';

import '../../models/draw_config.dart';

class _PortalTokens {
  const _PortalTokens._();

  // Draw-screen palette — dark magical world, aligned with Hub + Story.
  static const Color nightTop    = AppTheme.bgDeepest; // near-black navy
  static const Color nightMid    = AppTheme.bgDeep;    // deep sky
  static const Color nightBottom = AppTheme.bgHigh;    // rich violet

  static const Color cyanGlow  = AppTheme.gradientStart; // indigo #6366F1
  static const Color cyanSoft  = Color(0xFFD9CEFF);
  static const Color goldSpark = AppTheme.accentAmber;   // amber/gold

  static const Color portalFrameA = AppTheme.gradientStart;
  static const Color portalFrameB = AppTheme.gradientEnd;
  static const Color portalStroke = Color(0xFFCAB8FF);

  static const Color canvasPaperTop    = AppTheme.surfaceLight;
  static const Color canvasPaperBottom = Color(0xFFF1EDFF);
  static const Color canvasBorder      = Color(0xFFDCD2FF);

  static const Color dockGlass  = Color(0xAA1F1762);     // bgMid glass
  static const Color dockStroke = AppTheme.white25;      // glass border (25% white)
  static const Color dockShadow = Color(0x88040A16);
}

enum _DrawColor { blue, green, yellow, red }

enum _LoopSound { none, drawing, erasing }

enum _DrawStyle { watercolor, anime, cartoon, realistic }

extension _DrawStyleX on _DrawStyle {
  String get apiKey => const {
    _DrawStyle.watercolor: 'watercolor',
    _DrawStyle.anime:      'anime',
    _DrawStyle.cartoon:    'cartoon',
    _DrawStyle.realistic:  'realistic',
  }[this]!;

  String get label => const {
    _DrawStyle.watercolor: 'Watercolor',
    _DrawStyle.anime:      'Anime',
    _DrawStyle.cartoon:    'Cartoon',
    _DrawStyle.realistic:  'Realistic',
  }[this]!;

  String get emoji => const {
    _DrawStyle.watercolor: '💧',
    _DrawStyle.anime:      '🌸',
    _DrawStyle.cartoon:    '🖍️',
    _DrawStyle.realistic:  '📸',
  }[this]!;

  String get thumbnailAsset => const {
    _DrawStyle.watercolor: 'lib/assets/images/styles/style_watercolor.png',
    _DrawStyle.anime:      'lib/assets/images/styles/style_anime.png',
    _DrawStyle.cartoon:    'lib/assets/images/styles/style_cartoon.png',
    _DrawStyle.realistic:  'lib/assets/images/styles/style_realistic.png',
  }[this]!;

  Color get accent => const {
    _DrawStyle.watercolor: Color(0xFF4FC3F7),
    _DrawStyle.anime:      Color(0xFFF48FB1),
    _DrawStyle.cartoon:    Color(0xFFFFB74D),
    _DrawStyle.realistic:  Color(0xFF81C784),
  }[this]!;
}

const String _kLastStylePrefKey = 'magic_draw_last_style';

extension _DrawColorX on _DrawColor {
  Color get strokeColor => const {
    _DrawColor.blue: Color(0xFF2196F3),
    _DrawColor.green: Color(0xFF4CAF50),
    _DrawColor.yellow: Color(0xFFFFEB3B),
    _DrawColor.red: Color(0xFFF44336),
  }[this]!;

  Color get bubbleColor => const {
    _DrawColor.blue: Color(0xFF90CAF9),
    _DrawColor.green: Color(0xFFA5D6A7),
    _DrawColor.yellow: Color(0xFFFFF59D),
    _DrawColor.red: Color(0xFFEF9A9A),
  }[this]!;

  String get label => const {
    _DrawColor.blue: 'Blue',
    _DrawColor.green: 'Green',
    _DrawColor.yellow: 'Yellow',
    _DrawColor.red: 'Red',
  }[this]!;

  Color get glowColor => strokeColor.withOpacity(0.22);
}

class MagicDrawScreen extends StatefulWidget {
  const MagicDrawScreen({
    super.key,
    this.config = const DrawConfig.freeExplore(),
  });

  final DrawConfig config;

  @override
  State<MagicDrawScreen> createState() => _MagicDrawScreenState();
}

class _MagicDrawScreenState extends State<MagicDrawScreen>
    with TickerProviderStateMixin {
  final List<_DrawableShape> _shapes = [];
  List<Offset?> _activeStroke = [];

  bool _isDrawing    = false;
  _LoopSound _activeLoop = _LoopSound.none;
  int _invalidFrameCount = 0;
  bool _pinchActive = false;
  bool _wasPinchActive = false;    // previous-frame pinch state (for edge detection)
  bool _isErasing = false;
  int _eraseInvalidFrameCount = 0;
  Offset? _eraseCenter;
  double _eraseRadius = 0;

  // Move state
  int? _moveShapeIndex;          // index of the currently grabbed shape
  Offset? _lastPinchMidpoint;    // previous frame midpoint (for delta movement)
  static const double _moveSelectRadiusFactor = 2.5; // fraction of handScale

  // Color mode state
  bool _isColorMode = false;
  int _colorFistFrames = 0;    // frames fist has been held (entry trigger)
  int _colorHoldFrames = 0;    // frames same finger count has been held (confirm)
  int _colorTimeoutFrames = 0; // frames since last valid color gesture (auto-exit)
  int _lastFingerCount = -1;   // finger count in previous frame
  // Tuned for roughly 30fps camera feed
  static const int _colorFistEnterFrames  = 20;  // ~660ms hold to enter/exit
  static const int _colorConfirmFrames    = 20;  // ~660ms hold to confirm color
  static const int _colorTimeoutMaxFrames = 75;  // ~2.5s idle → auto-exit

  // Stroke smoothing state
  Offset? _smoothedPoint;          // EMA-smoothed tip position
  final List<Offset> _smoothBuf = []; // last N committed points for moving avg
  static const int _smoothBufSize = 3;
  static const double _smoothLerp = 0.35;

  // Temporal hysteresis for index finger detection
  // Keeps index marked as extended for up to N frames after detection drops.
  int _indexStableFrames = 0;
  static const int _indexHysteresisFrames = 3;

  // Relaxed thresholds — prefer "slightly wrong but continuous" over
  // "perfect but constantly breaking".
  static const double _fingerExtendRatio = 1.05;     // was 1.10
  static const double _indexExtendRatio  = 1.03;     // was 1.06
  static const double _thumbExtendRatio = 1.18;
  static const double _thumbExtendRatioForErase = 1.05;
  static const double _pinchClosedRatio = 0.45;
  static const double _pinchOpenRatio = 0.60;
  static const int _drawExitBufferFrames = 3;
  static const int _eraseExitBufferFrames = 3;

  // Input mode state
  InputMode _currentInputMode = InputMode.hand;
  DateTime? _lastTouchTime;

  // Dominance check: index strength must exceed each other finger by at least
  // this fraction of handScale. Small enough to be forgiving, large enough to
  // prevent accidental multi-finger drawing.
  static const double _dominanceMarginRatio = 0.08;

  static const double _strokeMovementRatio = 0.020;
  static const double _strokePointSpacingRatio = 0.08;

  static const _controlChannel = MethodChannel('magic_draw/control');
  static const _coordChannel = EventChannel('magic_draw/coordinates');

  late final AnimationController _starCtrl;
  late final AnimationController _ctaPulseCtrl;
  late final AnimationController _enchantCtrl;
  late final AnimationController _flashCtrl;

  final GlobalKey _canvasKey = GlobalKey();
  Rect? _canvasRect;

  List<Offset> _handLandmarks = [];
  StreamSubscription<dynamic>? _coordSub;

  _DrawColor _activeDrawColor = _DrawColor.blue;

  _TouchTool _touchTool = _TouchTool.draw;
  bool _showPalette = false;

  bool _isTransforming = false;
  List<_TransformSpark> _transformSparks = [];

  /// Last style the kid picked in the bottom-sheet, loaded from SharedPreferences
  /// on first frame and persisted on every successful choice. Used to highlight
  /// the previous selection in the chooser so the kid doesn't have to scan.
  _DrawStyle? _lastUsedStyle;

  static final Random _rng = Random();

  // ── Character companion controller ─────────────────────────────────────────
  late final CharacterAnimationController _characterController;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _loadLastUsedStyle();

    _starCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _ctaPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _enchantCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    _flashCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    // Character companion — idle-peek behaviour.
    _characterController = CharacterAnimationController();
    _characterController.startIdleTracking();

    _startTracking();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _starCtrl.dispose();
    _ctaPulseCtrl.dispose();
    _enchantCtrl.dispose();
    _flashCtrl.dispose();
    _stopTracking();
    SoundService.instance.stopLoop();
    _characterController.dispose();
    super.dispose();
  }

  /// Cancels the coordinate subscription and tells native to release the camera.
  void _stopTracking() {
    _coordSub?.cancel();
    _coordSub = null;
    _controlChannel.invokeMethod<void>('stop').catchError((_) {});
  }

  Future<void> _startTracking() async {
    try {
      await _controlChannel.invokeMethod<void>('start');
      debugPrint('Native hand-tracking started');
    } catch (error) {
      debugPrint('Could not start native tracking: $error');
    }

    _coordSub = _coordChannel.receiveBroadcastStream().listen((event) {
      if (!mounted) return;

      if (_currentInputMode == InputMode.touch) {
        if (_lastTouchTime != null &&
            DateTime.now().difference(_lastTouchTime!).inMilliseconds > 1500) {
          setState(() {
            _currentInputMode = InputMode.hand;
          });
        } else {
          // Still in touch mode lock-out. Drop camera frame to prevent clearing touch strokes.
          return;
        }
      }

      final map = Map<String, dynamic>.from(event as Map);
      final rawList = (map['landmarks'] as List?) ?? const [];
      final screenSize = MediaQuery.of(context).size;

      final screenLandmarks = rawList.map((entry) {
        final lm = Map<String, dynamic>.from(entry as Map);
        return Offset(
          (lm['x'] as num).toDouble() * screenSize.width,
          (lm['y'] as num).toDouble() * screenSize.height,
        );
      }).toList();

      final localLandmarks = _mapToCanvas(screenLandmarks);

      if (localLandmarks.length != 21) {
        setState(() {
          _handLandmarks = [];
          _pinchActive = false;
          _wasPinchActive = false;
          _moveShapeIndex = null;
          _lastPinchMidpoint = null;
          _isColorMode = false;
          _colorFistFrames = 0;
          _colorHoldFrames = 0;
          _colorTimeoutFrames = 0;
          _lastFingerCount = -1;
          _updateEraseState(eraseCondition: false);
          _updateDrawState(
            drawCondition: false,
            hardInvalidCondition: true,
          );
          _eraseCenter = null;
          _eraseRadius = 0;
        });
        _logDrawFrame(
          indexExtended: false,
          middleExtended: false,
          ringExtended: false,
          pinkyExtended: false,
          thumbExtended: false,
          thumbExtendedForErase: false,
          pinchRatio: double.nan,
          pinchClosed: false,
          pinchOpen: false,
          pinchActive: _pinchActive,
          drawCondition: false,
          hardInvalidCondition: true,
          indexDominant: false,
          indexStrength: 0,
          middleStrength: 0,
          ringStrength: 0,
          pinkyStrength: 0,
          isErasing: _isErasing,
          extendedFingersCount: 0,
        );
        return;
      }

      final palmCenter = _palmCenter(localLandmarks);
      final handScale = max(
        (localLandmarks[5] - localLandmarks[17]).distance,
        1.0,
      );

      // ── Finger extension strengths (tip−palm minus pip−palm) ──────────────
      // Positive = finger is reaching past its own PIP joint (extended).
      // Negative or near-zero = curled. Works across hand angles because it
      // measures each finger against itself, not against an absolute axis.
      final indexStrength = _fingerStrength(
        localLandmarks,
        pipIndex: 6,
        tipIndex: 8,
        palmCenter: palmCenter,
      );
      final middleStrength = _fingerStrength(
        localLandmarks,
        pipIndex: 10,
        tipIndex: 12,
        palmCenter: palmCenter,
      );
      final ringStrength = _fingerStrength(
        localLandmarks,
        pipIndex: 14,
        tipIndex: 16,
        palmCenter: palmCenter,
      );
      final pinkyStrength = _fingerStrength(
        localLandmarks,
        pipIndex: 18,
        tipIndex: 20,
        palmCenter: palmCenter,
      );

      // ── Legacy boolean flags (still used for thumb/erase/pinch logic) ─────
      final indexRaw = indexStrength > 0; // positive strength = clearly extended
      // Temporal hysteresis: keep index extended for up to N extra frames after
      // raw detection drops, so brief noise doesn't break an active stroke.
      bool indexExtended;
      if (indexRaw) {
        _indexStableFrames = _indexHysteresisFrames;
        indexExtended = true;
      } else if (_indexStableFrames > 0) {
        _indexStableFrames--;
        indexExtended = true;
      } else {
        indexExtended = false;
      }

      final middleExtended = middleStrength > 0;
      final ringExtended   = ringStrength   > 0;
      final pinkyExtended  = pinkyStrength  > 0;
      final thumbExtended = _isThumbExtended(
        localLandmarks,
        palmCenter: palmCenter,
      );
      final thumbExtendedForErase = _isThumbExtendedForErase(
        localLandmarks,
        palmCenter: palmCenter,
      );

      // ── Index dominance ───────────────────────────────────────────────────
      // The index must be stronger than every competing finger by a margin.
      // Using a margin normalised to handScale keeps it resolution-independent.
      final dominanceMargin = handScale * _dominanceMarginRatio;
      final indexDominant =
          indexStrength > middleStrength + dominanceMargin &&
          indexStrength > ringStrength   + dominanceMargin &&
          indexStrength > pinkyStrength  + dominanceMargin;

      final pinchRatio =
          (localLandmarks[4] - localLandmarks[8]).distance / handScale;
      final pinchClosed = pinchRatio < _pinchClosedRatio;
      final pinchOpen = pinchRatio > _pinchOpenRatio;


      final eraseCondition =
          indexExtended &&
          middleExtended &&
          ringExtended &&
          pinkyExtended &&
          thumbExtendedForErase;

      final nonIndexExtendedCount =
          (middleExtended ? 1 : 0) +
          (ringExtended ? 1 : 0) +
          (pinkyExtended ? 1 : 0) +
          (thumbExtended ? 1 : 0);

      // Start drawing: index must be dominant AND positive strength.
      final drawStartCondition =
          indexExtended && indexDominant && !pinchClosed;

      // Continue drawing: dominant index OR up to 2 others slightly raised
      // (tolerates natural hand relaxation mid-stroke).
      final drawContinueCondition =
          indexExtended &&
          (indexDominant || nonIndexExtendedCount <= 2) &&
          !pinchClosed &&
          !eraseCondition;

      final drawCondition = _isDrawing
          ? drawContinueCondition
          : drawStartCondition;

      // Hard-stop only on unambiguous intent change.
      final hardInvalidCondition = thumbExtended ||
          pinchClosed ||
          ((middleExtended ? 1 : 0) +
                  (ringExtended ? 1 : 0) +
                  (pinkyExtended ? 1 : 0)) >=
              2; // require 2+ other fingers clearly up before hard-stopping

      setState(() {
        _handLandmarks = localLandmarks;

        // ╔══════════════════════════════════════════════════════════════════════╗
        // ║ PRIORITY ORDER:                                                      ║
        // ║  0. TOUCH MODE  ← evaluated first, overrides hand if active         ║
        // ║  1. COLOR MODE  ← evaluated first, owns entire frame when active    ║
        // ║  2. PINCH/MOVE  ← only runs when color mode is inactive             ║
        // ║  3. ERASE/DRAW  ← only runs when above are both inactive            ║
        // ╚══════════════════════════════════════════════════════════════════════╝

        if (_currentInputMode == InputMode.hand) {
          // ── 1. COLOR MODE ────────────────────────────────────────────────────
          // Uses raw strengths (no hysteresis). Runs before anything else so
          // nothing can overwrite _isColorMode from underneath it.
          _updateColorMode(
            indexStrength: indexStrength,
            middleStrength: middleStrength,
            ringStrength: ringStrength,
            pinkyStrength: pinkyStrength,
          );

          if (_isColorMode) {
            // Color mode owns this frame. Hard-stop draw; skip pinch entirely.
            if (_isDrawing) _commitActiveStroke();
            _isDrawing = false;
            _invalidFrameCount = 0;
            _eraseCenter = null;
            _eraseRadius = 0;
            // Keep _wasPinchActive = true so _updateMoveState won't see a
            // false rising edge when color mode eventually exits.
            _wasPinchActive = true;
          } else {
            // ── 2. PINCH / MOVE ──────────────────────────────────────────────────
            _updatePinchState(pinchClosed: pinchClosed, pinchOpen: pinchOpen);
            _updateMoveState(landmarks: localLandmarks, handScale: handScale);

            if (_pinchActive) {
              if (_isDrawing) _commitActiveStroke();
              _isDrawing = false;
              _invalidFrameCount = 0;
              _eraseCenter = null;
              _eraseRadius = 0;
              _wasPinchActive = true;
            } else {
              _wasPinchActive = false;

              // ── 3. ERASE / DRAW ──────────────────────────────────────────────────
              _updateEraseState(eraseCondition: eraseCondition);

              if (_isErasing) {
                _eraseCenter = palmCenter;
                _eraseRadius = handScale * 0.8;
                _applyErase(_eraseCenter!, _eraseRadius);
                _updateDrawState(
                  drawCondition: false,
                  hardInvalidCondition: false,
                );
              } else {
                _eraseCenter = null;
                _eraseRadius = 0;
                _updateDrawState(
                  drawCondition: drawCondition,
                  hardInvalidCondition: hardInvalidCondition,
                );
                if (_isDrawing) {
                  // Hand-drawing active = user is interacting.
                  _characterController.onUserInteraction();
                  _appendStrokePoint(localLandmarks[8], handScale);
                }
              }
            }
          }
        }
      });




      _logDrawFrame(
        indexExtended: indexExtended,
        middleExtended: middleExtended,
        ringExtended: ringExtended,
        pinkyExtended: pinkyExtended,
        thumbExtended: thumbExtended,
        thumbExtendedForErase: thumbExtendedForErase,
        pinchRatio: pinchRatio,
        pinchClosed: pinchClosed,
        pinchOpen: pinchOpen,
        pinchActive: _pinchActive,
        drawCondition: drawCondition,
        hardInvalidCondition: hardInvalidCondition,
        indexDominant: indexDominant,
        indexStrength: indexStrength,
        middleStrength: middleStrength,
        ringStrength: ringStrength,
        pinkyStrength: pinkyStrength,
        isErasing: _isErasing,
        extendedFingersCount: (indexExtended ? 1 : 0) +
            (middleExtended ? 1 : 0) +
            (ringExtended ? 1 : 0) +
            (pinkyExtended ? 1 : 0) +
            (thumbExtended ? 1 : 0),
      );
    }, onError: (error) => debugPrint('Coordinate stream error: $error'));
  }

  void _scheduleCanvasRectUpdate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final context = _canvasKey.currentContext;
      if (context == null) return;

      final renderObject = context.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;

      final topLeft = renderObject.localToGlobal(Offset.zero);
      final rect = topLeft & renderObject.size;

      final previous = _canvasRect;
      final changed =
          previous == null ||
          (previous.left - rect.left).abs() > 0.5 ||
          (previous.top - rect.top).abs() > 0.5 ||
          (previous.width - rect.width).abs() > 0.5 ||
          (previous.height - rect.height).abs() > 0.5;

      if (changed) {
        setState(() {
          _canvasRect = rect;
        });
      }
    });
  }

  List<Offset> _mapToCanvas(List<Offset> screenLandmarks) {
    final rect = _canvasRect;
    if (rect == null || screenLandmarks.isEmpty) return [];
    return screenLandmarks
        .map((point) => Offset(point.dx - rect.left, point.dy - rect.top))
        .toList();
  }

  Offset _palmCenter(List<Offset> landmarks) {
    return Offset(
      (landmarks[0].dx +
              landmarks[5].dx +
              landmarks[9].dx +
              landmarks[13].dx +
              landmarks[17].dx) /
          5,
      (landmarks[0].dy +
              landmarks[5].dy +
              landmarks[9].dy +
              landmarks[13].dy +
              landmarks[17].dy) /
          5,
    );
  }

  bool _isFingerExtended(
    List<Offset> landmarks, {
    required int pipIndex,
    required int tipIndex,
    required Offset palmCenter,
    double extendRatio = _fingerExtendRatio,
  }) {
    final tipDistance = (landmarks[tipIndex] - palmCenter).distance;
    final pipDistance = (landmarks[pipIndex] - palmCenter).distance;
    return tipDistance > pipDistance * extendRatio;
  }

  /// Raw extension strength: how far the tip reaches past its own PIP joint.
  /// Positive  = finger is extended outward from the PIP.
  /// Near-zero = finger is roughly at the PIP level (semi-curled).
  /// Negative  = finger is fully curled (tip inside PIP radius).
  double _fingerStrength(
    List<Offset> landmarks, {
    required int pipIndex,
    required int tipIndex,
    required Offset palmCenter,
  }) {
    final tipDistance = (landmarks[tipIndex] - palmCenter).distance;
    final pipDistance = (landmarks[pipIndex] - palmCenter).distance;
    return tipDistance - pipDistance;
  }

  bool _isThumbExtended(List<Offset> landmarks, {required Offset palmCenter}) {
    final thumbTipDistance = (landmarks[4] - palmCenter).distance;
    final thumbIpDistance = (landmarks[3] - palmCenter).distance;
    return thumbTipDistance > thumbIpDistance * _thumbExtendRatio;
  }

  bool _isThumbExtendedForErase(
    List<Offset> landmarks, {
    required Offset palmCenter,
  }) {
    final thumbTipDistance = (landmarks[4] - palmCenter).distance;
    final thumbIpDistance = (landmarks[3] - palmCenter).distance;
    return thumbTipDistance > thumbIpDistance * _thumbExtendRatioForErase;
  }

  void _updatePinchState({required bool pinchClosed, required bool pinchOpen}) {
    if (_pinchActive) {
      if (pinchOpen) {
        _pinchActive = false;
      }
      return;
    }

    if (pinchClosed) {
      _pinchActive = true;
    }
  }

  void _updateDrawState({
    required bool drawCondition,
    required bool hardInvalidCondition,
  }) {
    if (hardInvalidCondition) {
      if (_isDrawing) {
        _commitActiveStroke();
      }
      _isDrawing = false;
      _invalidFrameCount = 0;
      _syncLoopSound();
      return;
    }

    if (drawCondition) {
      _isDrawing = true;
      _invalidFrameCount = 0;
      _syncLoopSound();
      return;
    }

    _invalidFrameCount += 1;
    if (_invalidFrameCount < _drawExitBufferFrames) {
      return;
    }

    if (_isDrawing) {
      _commitActiveStroke();
    }

    _isDrawing = false;
    _invalidFrameCount = 0;
    _syncLoopSound();
  }

  void _syncLoopSound() {
    final desired = _isErasing
        ? _LoopSound.erasing
        : _isDrawing
            ? _LoopSound.drawing
            : _LoopSound.none;
    if (desired == _activeLoop) return;
    _activeLoop = desired;
    SoundService.instance.stopLoop();
    if (desired == _LoopSound.drawing) {
      SoundService.instance.playLoop('drawing/drawing.wav');
    } else if (desired == _LoopSound.erasing) {
      SoundService.instance.playLoop('drawing/Ereasing.wav');
    }
  }

  void _updateEraseState({required bool eraseCondition}) {
    if (eraseCondition) {
      _isErasing = true;
      _eraseInvalidFrameCount = 0;
      _syncLoopSound();
      return;
    }

    _eraseInvalidFrameCount += 1;
    if (_eraseInvalidFrameCount < _eraseExitBufferFrames) {
      return;
    }

    _isErasing = false;
    _eraseInvalidFrameCount = 0;
    _syncLoopSound();
  }

  /// Called every frame from within setState to handle pinch-grab-move-drop.
  ///
  /// Design:
  ///   • Selection happens exactly ONCE — on the rising edge of _pinchActive.
  ///   • During active pinch the selection is locked (no re-selection).
  ///   • Movement uses frame-to-frame delta so shapes never jump.
  ///   • When pinch releases the state is wiped immediately.
  void _updateMoveState({
    required List<Offset> landmarks,
    required double handScale,
  }) {
    final bool pinchJustStarted = _pinchActive && !_wasPinchActive;

    // ── Pinch released ────────────────────────────────────────────────────────
    if (!_pinchActive) {
      _moveShapeIndex = null;
      _lastPinchMidpoint = null;
      return;
    }

    // ── Compute midpoint (thumb tip 4 + index tip 8) ─────────────────────────
    final midpoint = (landmarks[4] + landmarks[8]) / 2;

    // ── Rising edge: grab nearest shape once ─────────────────────────────────
    if (pinchJustStarted) {
      final selectRadius = handScale * _moveSelectRadiusFactor;
      double bestDist = double.infinity;
      int? bestIdx;

      // Iterate in reverse so the most recently drawn shape wins ties.
      for (int i = _shapes.length - 1; i >= 0; i--) {
        final dist = (_shapes[i].center - midpoint).distance;
        if (dist < selectRadius && dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
        }
      }

      _moveShapeIndex = bestIdx; // null → pinch in empty space, do nothing
      _lastPinchMidpoint = midpoint; // seed the midpoint to avoid first-frame jump
      return;
    }

    // ── Subsequent frames: apply delta to selected shape ──────────────────────
    if (_moveShapeIndex != null && _lastPinchMidpoint != null) {
      final delta = midpoint - _lastPinchMidpoint!;
      _shapes[_moveShapeIndex!].offset += delta;
    }
    _lastPinchMidpoint = midpoint;
  }

  /// Color selection gesture handler.
  ///
  /// Entry  : hold a closed fist (~660 ms) while NOT erasing or pinching.
  /// In mode: count extended non-thumb fingers → color; hold that count ~660 ms to confirm.
  /// Exit   : show fist again for ~660 ms, OR no valid gesture for ~2.5 s.
  ///
  /// Uses RAW strength values (sign = extended) so the drawing-continuity
  /// hysteresis on indexExtended does NOT interfere with fist detection.
  void _updateColorMode({
    required double indexStrength,
    required double middleStrength,
    required double ringStrength,
    required double pinkyStrength,
  }) {
    // Derive clean booleans from the sign of the raw strength.
    // A finger is "extended" only when its strength is clearly positive.
    final idxOn = indexStrength > 0;
    final midOn = middleStrength > 0;
    final rngOn = ringStrength > 0;
    final pkyOn = pinkyStrength > 0;
    final isFist = !idxOn && !midOn && !rngOn && !pkyOn;

    // ── Entry: not yet in color mode ─────────────────────────────────────────
    if (!_isColorMode) {
      // Do NOT enter if erasing or pinching (drawing is blocked once we're in).
      if (_isErasing || _pinchActive) {
        _colorFistFrames = 0;
        return;
      }

      if (isFist) {
        _colorFistFrames++;
        debugPrint('COLOR_MODE fistFrames=$_colorFistFrames / $_colorFistEnterFrames');
        if (_colorFistFrames >= _colorFistEnterFrames) {
          _isColorMode = true;
          _colorFistFrames = 0;
          _colorHoldFrames = 0;
          _colorTimeoutFrames = 0;
          _lastFingerCount = -1;
          debugPrint('COLOR_MODE entered');
        }
      } else {
        _colorFistFrames = 0;
      }
      return;
    }

    // ── In color mode ─────────────────────────────────────────────────────────
    final fingerCount =
        (idxOn ? 1 : 0) + (midOn ? 1 : 0) + (rngOn ? 1 : 0) + (pkyOn ? 1 : 0);

    // Exit: fist held inside color mode
    if (isFist) {
      _colorHoldFrames = 0;
      _colorTimeoutFrames++;
      debugPrint('COLOR_MODE exitFistFrames=$_colorTimeoutFrames / $_colorFistEnterFrames');
      if (_colorTimeoutFrames >= _colorFistEnterFrames) {
        _isColorMode = false;
        _colorFistFrames = 0;
        _colorHoldFrames = 0;
        _colorTimeoutFrames = 0;
        _lastFingerCount = -1;
        debugPrint('COLOR_MODE exited (fist)');
      }
      return;
    }

    // Valid gesture — reset exit counter
    _colorTimeoutFrames = 0;

    // Only accept 1–4 fingers
    if (fingerCount < 1 || fingerCount > 4) {
      _colorHoldFrames = 0;
      return;
    }

    // Hold-to-confirm: same finger count must be stable
    if (fingerCount == _lastFingerCount) {
      _colorHoldFrames++;
    } else {
      _lastFingerCount = fingerCount;
      _colorHoldFrames = 0;
    }

    debugPrint(
      'COLOR_MODE fingerCount=$fingerCount '
      'holdFrames=$_colorHoldFrames / $_colorConfirmFrames '
      'color=${_fingerCountToColor(fingerCount)?.label ?? "none"}',
    );

    if (_colorHoldFrames >= _colorConfirmFrames) {
      final selected = _fingerCountToColor(fingerCount);
      if (selected != null && selected != _activeDrawColor) {
        _activeDrawColor = selected;
        _colorHoldFrames = 0;
        debugPrint('COLOR_MODE applied color=${selected.label}');
      }
    }
  }

  /// Maps 1–4 fingers to a draw color; returns null for invalid counts.
  _DrawColor? _fingerCountToColor(int count) => const {
    1: _DrawColor.blue,
    2: _DrawColor.green,
    3: _DrawColor.yellow,
    4: _DrawColor.red,
  }[count];

  void _appendStrokePoint(Offset rawPoint, double handScale) {
    if (!_isInsideCanvas(rawPoint)) {
      if (_activeStroke.isNotEmpty && _activeStroke.last != null) {
        _activeStroke.add(null);
      }
      // Keep smoothed state so next valid point blends in cleanly.
      return;
    }

    // ── Stage 1: Exponential moving average ──────────────────────────────────
    // Blend toward the raw point gradually to dampen per-frame jitter.
    final ema = _smoothedPoint == null
        ? rawPoint
        : Offset.lerp(_smoothedPoint!, rawPoint, _smoothLerp)!;
    _smoothedPoint = ema;

    // ── Stage 2: Moving-average over last N EMA points ───────────────────────
    _smoothBuf.add(ema);
    if (_smoothBuf.length > _smoothBufSize) {
      _smoothBuf.removeAt(0);
    }
    final point = _smoothBuf.fold(Offset.zero, (a, b) => a + b) /
        _smoothBuf.length.toDouble();

    // ── Minimum-movement gate ────────────────────────────────────────────────
    final lastPoint = _lastStrokePoint();
    final minMovement = max(1.5, handScale * _strokeMovementRatio);
    final pointSpacing = max(2.5, handScale * _strokePointSpacingRatio);

    if (lastPoint == null ||
        _activeStroke.isEmpty ||
        _activeStroke.last == null) {
      _activeStroke.add(point);
      return;
    }

    final distance = (point - lastPoint).distance;
    if (distance < minMovement) {
      return;
    }

    // ── Interpolate to fill any gap caused by fast movement ──────────────────
    final segments = max(1, (distance / pointSpacing).floor());
    for (int i = 1; i <= segments; i++) {
      final t = i / segments;
      _activeStroke.add(Offset.lerp(lastPoint, point, t)!);
    }
  }

  Offset? _lastStrokePoint() {
    for (int i = _activeStroke.length - 1; i >= 0; i--) {
      final point = _activeStroke[i];
      if (point != null) {
        return point;
      }
    }
    return null;
  }

  Size _canvasSize() {
    final context = _canvasKey.currentContext;
    if (context == null) {
      return Size.zero;
    }

    final renderObject = context.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      return renderObject.size;
    }

    return Size.zero;
  }

  bool _isInsideCanvas(Offset point) {
    final size = _canvasSize();
    if (size == Size.zero) {
      return false;
    }

    return point.dx >= 0 &&
        point.dy >= 0 &&
        point.dx <= size.width &&
        point.dy <= size.height;
  }

  void _commitActiveStroke() {
    final committedPoints = List<Offset?>.from(_activeStroke);
    while (committedPoints.isNotEmpty && committedPoints.last == null) {
      committedPoints.removeLast();
    }
    while (committedPoints.isNotEmpty && committedPoints.first == null) {
      committedPoints.removeAt(0);
    }

    if (committedPoints.any((point) => point != null)) {
      _shapes.add(
        _DrawableShape(points: committedPoints, color: _activeDrawColor),
      );
    }

    _activeStroke = [];
    _smoothedPoint = null;
    _smoothBuf.clear();
  }

  void _applyErase(Offset center, double radius) {
    _activeStroke = _erasePoints(_activeStroke, center, radius);

    final updated = <_DrawableShape>[];
    for (final shape in _shapes) {
      final worldPoints = shape.points
          .map((point) => point == null ? null : point + shape.offset)
          .toList();

      final erased = _erasePoints(worldPoints, center, radius);
      final hasRemainingPoints = erased.any((point) => point != null);
      if (!hasRemainingPoints) {
        continue;
      }

      final localPoints = erased
          .map((point) => point == null ? null : point - shape.offset)
          .toList();

      updated.add(
        _DrawableShape(points: localPoints, color: shape.color)
          ..offset = shape.offset,
      );
    }

    _shapes
      ..clear()
      ..addAll(updated);
  }

  List<Offset?> _erasePoints(
    List<Offset?> points,
    Offset center,
    double radius,
  ) {
    final result = <Offset?>[];
    final radiusSquared = radius * radius;
    bool previousWasErased = false;

    for (final point in points) {
      if (point == null) {
        result.add(null);
        previousWasErased = false;
        continue;
      }

      final dx = point.dx - center.dx;
      final dy = point.dy - center.dy;
      final inside = dx * dx + dy * dy <= radiusSquared;

      if (inside) {
        if (!previousWasErased && result.isNotEmpty && result.last != null) {
          result.add(null);
        }
        previousWasErased = true;
      } else {
        result.add(point);
        previousWasErased = false;
      }
    }

    return result;
  }

  void _logDrawFrame({
    required bool indexExtended,
    required bool middleExtended,
    required bool ringExtended,
    required bool pinkyExtended,
    required bool thumbExtended,
    required bool thumbExtendedForErase,
    required double pinchRatio,
    required bool pinchClosed,
    required bool pinchOpen,
    required bool pinchActive,
    required bool drawCondition,
    required bool hardInvalidCondition,
    required bool indexDominant,
    required double indexStrength,
    required double middleStrength,
    required double ringStrength,
    required double pinkyStrength,
    required bool isErasing,
    required int extendedFingersCount,
  }) {
    // Per-frame draw diagnostics intentionally removed (was flooding console).
  }

  void _onTouchStart(Offset position) {
    // Any touch = user is active → hide character + reset idle timer.
    _characterController.onUserInteraction();
    setState(() {
      _currentInputMode = InputMode.touch;
      _lastTouchTime = DateTime.now();

      // Clear out other hand-modes to not conflict
      _invalidFrameCount = 0;
      _isColorMode = false;
      _pinchActive = false;
      _moveShapeIndex = null;

      if (_touchTool == _TouchTool.erase) {
        _isErasing = true;
        _isDrawing = false;
        _eraseCenter = position;
        _eraseRadius = 40.0;
        _applyErase(position, _eraseRadius);
        _syncLoopSound();
      } else {
        _isErasing = false;
        _eraseCenter = null;
        _eraseRadius = 0;
        
        if (_isDrawing && _activeStroke.isNotEmpty) {
          _commitActiveStroke();
        }
        _isDrawing = true;
        _activeStroke = [position];
        _syncLoopSound();
      }
    });
  }

  void _onTouchUpdate(Offset position) {
    debugPrint("TOUCH UPDATE at $position");
    // Continuous touch = user is still active.
    _characterController.onUserInteraction();
    setState(() {
      _currentInputMode = InputMode.touch;
      _lastTouchTime = DateTime.now();

      if (_touchTool == _TouchTool.erase) {
        _isErasing = true;
        _eraseCenter = position;
        _eraseRadius = 40.0;
        _applyErase(position, _eraseRadius);
      } else if (_isDrawing) {
        // Feed into existing shape drawing pipeline, 1.0 dummy scale handles well
        _appendStrokePoint(position, 1.0);
      }
    });
  }

  void _onTouchEnd() {
    debugPrint("TOUCH END");
    setState(() {
      if (_isErasing) {
        _isErasing = false;
        _eraseCenter = null;
        _eraseRadius = 0;
      }
      if (_isDrawing) {
        _commitActiveStroke();
        _isDrawing = false;
        _invalidFrameCount = 0;
      }
      _syncLoopSound();
    });
  }

  void _clearCanvas() {
    setState(() {
      _shapes.clear();
      _activeStroke.clear();
      _isDrawing = false;
      _invalidFrameCount = 0;
      _isErasing = false;
      _eraseInvalidFrameCount = 0;
      _eraseCenter = null;
      _eraseRadius = 0;
      _showPalette = false;
      _smoothedPoint = null;
      _smoothBuf.clear();
      _indexStableFrames = 0;
      // Move state reset
      _moveShapeIndex = null;
      _lastPinchMidpoint = null;
      _wasPinchActive = false;
      // Color mode reset
      _isColorMode = false;
      _colorFistFrames = 0;
      _colorHoldFrames = 0;
      _colorTimeoutFrames = 0;
      _lastFingerCount = -1;
      
      // Input mode reset
      _currentInputMode = InputMode.hand;
      _lastTouchTime = null;
    });
  }

  bool get _hasDrawing {
    final hasShapePoints = _shapes.any(
      (shape) => shape.points.any((point) => point != null),
    );
    final hasActivePoints = _activeStroke.any((point) => point != null);
    return hasShapePoints || hasActivePoints;
  }

  _DrawingSnapshot _buildSnapshot() {
    final copiedShapes = _shapes.map((shape) => shape.copy()).toList();
    if (_activeStroke.any((point) => point != null)) {
      copiedShapes.add(
        _DrawableShape(
          points: List<Offset?>.from(_activeStroke),
          color: _activeDrawColor,
        ),
      );
    }
    return _DrawingSnapshot(shapes: copiedShapes);
  }

  List<_TransformSpark> _buildTransformSparks(List<_DrawableShape> shapes) {
    final anchors = <Offset>[];
    for (final shape in shapes) {
      // Collect midpoints of each contiguous stroke segment
      Offset? segStart;
      for (final point in shape.points) {
        if (point == null) {
          segStart = null;
          continue;
        }
        final worldPoint = point + shape.offset;
        if (segStart == null) {
          segStart = worldPoint;
        } else {
          anchors.add((segStart + worldPoint) / 2);
          segStart = worldPoint;
        }
      }
    }

    if (anchors.isEmpty) return const [];
    anchors.shuffle(_rng);

    const sparkColors = [
      Color(0xFFB7A7FF),
      Color(0xFFD2BEFF),
      Color(0xFFE6D8FF),
      Color(0xFFFFFFFF),
    ];

    final count = min(anchors.length, 60);
    return List.generate(count, (index) {
      final angle = _rng.nextDouble() * 2 * pi;
      final distance = 6 + _rng.nextDouble() * 28;
      return _TransformSpark(
        anchor: anchors[index],
        drift: Offset(cos(angle) * distance, sin(angle) * distance),
        size: 1.1 + _rng.nextDouble() * 1.9,
        seed: _rng.nextDouble(),
        color: sparkColors[_rng.nextInt(sparkColors.length)],
      );
    });
  }

  Future<void> _loadLastUsedStyle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kLastStylePrefKey);
      if (saved == null || !mounted) return;
      final match = _DrawStyle.values.firstWhere(
        (s) => s.apiKey == saved,
        orElse: () => _DrawStyle.cartoon,
      );
      setState(() => _lastUsedStyle = match);
    } catch (_) {
      // SharedPreferences failure is non-fatal — chooser just won't pre-mark.
    }
  }

  Future<void> _persistLastUsedStyle(_DrawStyle style) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastStylePrefKey, style.apiKey);
    } catch (_) {
      // Best-effort: silent on failure.
    }
  }

  /// Opens a small modern bottom-sheet letting the kid pick the AI render style
  /// before the Bring-to-Life flow fires. Returns null if the sheet is dismissed.
  Future<_DrawStyle?> _showStyleChooser() {
    return showModalBottomSheet<_DrawStyle>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (sheetCtx) => _StyleChooserSheet(lastUsed: _lastUsedStyle),
    );
  }

  Future<void> _bringToLife() async {
    final snapshot = _buildSnapshot();
    if (snapshot.shapes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Draw something first to start the magic.'),
        ),
      );
      return;
    }

    final chosenStyle = await _showStyleChooser();
    if (chosenStyle == null || !mounted) return; // kid swiped down — cancel

    _lastUsedStyle = chosenStyle;
    unawaited(_persistLastUsedStyle(chosenStyle));

    setState(() {
      _showPalette = false;
      _isTransforming = true;
      _transformSparks = _buildTransformSparks(snapshot.shapes);
    });

    // Fire AI generation early — runs in parallel with the enchant animation.
    // The Future is passed through the result screens so the image can appear
    // whenever it's ready (usually 2-3 min) without blocking the kid.
    final imageFuture = _generateDrawingImage(snapshot, chosenStyle);

    // Single controller drives all three phases: enchant → burst → dissolve
    await _enchantCtrl.forward(from: 0);
    if (!mounted) return;

    // Flash peaks at 160ms — navigate at peak so the seam is hidden
    unawaited(_flashCtrl.forward(from: 0));
    await Future.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;

    // Release camera before entering result screen — sport screens need it.
    _stopTracking();

    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        reverseTransitionDuration: Duration.zero,
        // No route chrome — only the Hero animates
        transitionsBuilder: (_, __, ___, child) => child,
        pageBuilder: (_, __, ___) =>
            _MagicResultScreen(
              snapshot: snapshot,
              prompt: null,
              imageFuture: imageFuture,
              isFreeMode: widget.config.mode == DrawMode.freeExplore,
            ),
      ),
    );

    // Returned to draw screen — restart hand tracking.
    if (mounted) _startTracking();

    _resetTransformState();
  }

  /// Render the snapshot to a 512×512 PNG and upload to the story API.
  /// Returns the AI-generated image b64, or null on failure.
  Future<String?> _generateDrawingImage(
    _DrawingSnapshot snapshot,
    _DrawStyle style,
  ) async {
    final sessionId = widget.config.sessionId;
    try {
      // Off-screen render: white background + strokes at 512×512
      const w = 512.0;
      const h = 512.0;
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, w, h));
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, w, h),
        Paint()..color = Colors.white,
      );
      _PreviewSketchPainter(shapes: snapshot.shapes, magical: false, progress: 1.0)
          .paint(canvas, const Size(w, h));
      final picture = recorder.endRecording();
      final img = await picture.toImage(w.toInt(), h.toInt());
      final bytes = await img.toByteData(format: ImageByteFormat.png);
      img.dispose();
      if (bytes == null) return null;
      final sketchB64 = base64Encode(bytes.buffer.asUint8List());

      final result = sessionId != null
          ? await StoryAiService().submitDrawing(
              sessionId: sessionId,
              sketchB64: sketchB64,
              style: style.apiKey,
            )
          : await StoryAiService().submitFreeDrawing(
              sketchB64: sketchB64,
              style: style.apiKey,
            );

      final b64 = result?['generated_image_b64'] as String?;
      return (b64 != null && b64.isNotEmpty) ? b64 : null;
    } catch (e) {
      debugPrint('Drawing generation error: $e');
      return null;
    }
  }

  void _resetTransformState() {
    if (!mounted) return;
    _enchantCtrl.stop();
    _flashCtrl.stop();
    setState(() {
      _enchantCtrl.value = 0;
      _flashCtrl.value = 0;
      _transformSparks = [];
      _isTransforming = false;
    });
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        _BubbleIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [
                  AppTheme.surfaceGlass,
                  AppTheme.white08,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: Colors.white.withOpacity(0.30),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: _PortalTokens.cyanGlow.withOpacity(0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Magic Lab',
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.config.taskPrompt ?? 'Draw it, then spark it to life',
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _BubbleIconButton(icon: Icons.refresh_rounded, onTap: _clearCanvas),
      ],
    );
  }

  Widget _buildCanvasArea(double enchantProgress) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_PortalTokens.portalFrameA, _PortalTokens.portalFrameB],
        ),
        border: Border.all(
          color: _PortalTokens.portalStroke.withOpacity(0.55),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: _PortalTokens.cyanGlow.withOpacity(0.28),
            blurRadius: 24,
            spreadRadius: 1,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: _PortalTokens.goldSpark.withOpacity(0.14),
            blurRadius: 20,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) => _onTouchStart(details.localPosition),
          onPanUpdate: (details) => _onTouchUpdate(details.localPosition),
          onPanEnd: (_) => _onTouchEnd(),
          child: Stack(
            children: [
              Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _PortalTokens.canvasPaperTop,
                      _PortalTokens.canvasPaperBottom,
                    ],
                  ),
                  border: Border.all(
                    color: _PortalTokens.canvasBorder,
                    width: 1,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _starCtrl,
                builder: (context, _) {
                  return IgnorePointer(
                    child: CustomPaint(
                      painter: _CanvasSparklePainter(progress: _starCtrl.value),
                      child: const SizedBox.expand(),
                    ),
                  );
                },
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _starCtrl,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _PortalBorderSparkPainter(
                        progress: _starCtrl.value,
                      ),
                      child: const SizedBox.expand(),
                    );
                  },
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.08,
                      colors: [
                        Colors.transparent,
                        AppTheme.bgMid.withOpacity(0.25),
                      ],
                      stops: const [0.72, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                key: _canvasKey,
                color: Colors.transparent,
                child: AnimatedBuilder(
                  animation: _enchantCtrl,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _SketchCanvasPainter(
                        shapes: _shapes,
                        activeStroke: _activeStroke,
                        landmarks: _handLandmarks,
                        selectedShape:
                            _moveShapeIndex != null && _moveShapeIndex! < _shapes.length
                                ? _shapes[_moveShapeIndex!]
                                : null,
                        drawColor: _activeDrawColor,
                        gestureMode: _isErasing
                            ? _GestureMode.erasing
                            : _isDrawing
                            ? _GestureMode.drawing
                            : _GestureMode.idle,
                        eraseCenter: _eraseCenter,
                        eraseRadius: _eraseRadius,
                        enchantProgress: enchantProgress,
                        transformSparks: _transformSparks,
                        drawParticles: const <_DrawingParticle>[],
                      ),
                      child: const SizedBox.expand(),
                    );
                  },
                ),
              ),
            ),
            Positioned(top: 8, left: 8, right: 8, child: _buildTopBar()),
            // Bottom-left: compact mode pill
            // Bottom-right: compact color dots
            // Both fade while actively drawing so the canvas stays clean.
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: _isDrawing ? 0.30 : 0.82,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildCompactModeIndicator(),
                      _buildCompactColorDots(),
                    ],
                  ),
                ),
              ),
            ),
            if (_showPalette)
              Positioned(
                left: 12,
                right: 12,
                bottom: 14,
                child: _buildFloatingPalette(),
              ),
            if (_handLandmarks.isEmpty && !_isTransforming && _lastTouchTime == null)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _starCtrl,
                    builder: (context, _) {
                      return _HandMagicHint(progress: _starCtrl.value);
                    },
                  ),
                ),
              ),
            // Canvas-scoped flash — covers the navigation seam
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _flashCtrl,
                  builder: (_, __) {
                    final t = _flashCtrl.value;
                    final opacity = t < 0.4
                        ? (t / 0.4)
                        : ((1.0 - t) / 0.6).clamp(0.0, 1.0);
                    if (opacity < 0.01) return const SizedBox.shrink();
                    return ColoredBox(
                      color: Color.fromRGBO(255, 255, 255, opacity),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildColorPalette() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: _DrawColor.values.map((color) {
          return _ColorBubbleButton(
            color: color,
            selected: _activeDrawColor == color,
            onTap: () {
              setState(() {
                _activeDrawColor = color;
                _showPalette = false;
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFloatingPalette() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: _PortalTokens.dockGlass,
        border: Border.all(color: _PortalTokens.dockStroke, width: 1),
        boxShadow: [
          BoxShadow(
            color: _PortalTokens.cyanGlow.withOpacity(0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: _buildColorPalette(),
    );
  }

  // Compact mode indicator pill — replaces the large top-right overlay.
  Widget _buildCompactModeIndicator() {
    final mode = _isErasing
        ? _GestureMode.erasing
        : (_pinchActive && _moveShapeIndex != null)
        ? _GestureMode.moving
        : _isColorMode
        ? _GestureMode.colorMode
        : _isDrawing
        ? _GestureMode.drawing
        : _GestureMode.idle;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xBB1F1762), // semi-transparent Hub skyMid
        border: Border.all(color: mode.accentColor.withOpacity(0.40), width: 1),
        boxShadow: [
          BoxShadow(
            color: mode.accentColor.withOpacity(0.20),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(mode.icon, color: mode.accentColor, size: 14),
          const SizedBox(width: 6),
          Text(
            mode.label,
            style: GoogleFonts.nunito(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  // Compact color dots row — replaces the large top-right color panel.
  Widget _buildCompactColorDots() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xBB1F1762),
        border: Border.all(
          color: Colors.white.withOpacity(0.22),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _DrawColor.values.map((color) {
          final isActive = _activeDrawColor == color;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: isActive ? 20 : 16,
              height: isActive ? 20 : 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.bubbleColor,
                border: Border.all(
                  color: isActive ? Colors.white : color.strokeColor.withOpacity(0.35),
                  width: isActive ? 2.0 : 1.0,
                ),
                boxShadow: [
                  if (isActive)
                    BoxShadow(
                      color: color.strokeColor.withOpacity(0.55),
                      blurRadius: 8,
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGestureStatusOverlay() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _buildModeIndicator(),
        const SizedBox(height: 10),
        _buildGestureColorIndicator(),
      ],
    );
  }

  Widget _buildModeIndicator() {
    final hasHand = _handLandmarks.length == 21;
    final mode = _isErasing
        ? _GestureMode.erasing
        : (_pinchActive && _moveShapeIndex != null)
        ? _GestureMode.moving
        : _isColorMode
        ? _GestureMode.colorMode
        : _isDrawing
        ? _GestureMode.drawing
        : _GestureMode.idle;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _PortalTokens.dockGlass.withOpacity(0.94),
        border: Border.all(color: mode.accentColor.withOpacity(0.36), width: 1),
        boxShadow: [
          BoxShadow(
            color: mode.accentColor.withOpacity(0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 152),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: mode.accentColor.withOpacity(0.18),
                border: Border.all(
                  color: mode.accentColor.withOpacity(0.34),
                  width: 1,
                ),
              ),
              child: Icon(mode.icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mode.label,
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hasHand ? mode.hint : 'Show your hand',
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGestureColorIndicator() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _PortalTokens.dockGlass.withOpacity(0.94),
        border: Border.all(
          color: _PortalTokens.portalStroke.withOpacity(0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _PortalTokens.cyanGlow.withOpacity(0.14),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gesture Color',
            style: GoogleFonts.nunito(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: _DrawColor.values.map((color) {
              final isActive = _activeDrawColor == color;
              const progress = 0.0;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 160),
                  scale: isActive ? 1.12 : 1 + (progress * 0.06),
                  curve: Curves.easeOut,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.bubbleColor,
                      border: Border.all(
                        color: isActive
                            ? Colors.white
                            : color.strokeColor.withOpacity(
                                0.28 + progress * 0.48,
                              ),
                        width: isActive ? 2.1 : 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.strokeColor.withOpacity(
                            isActive ? 0.50 : 0.16 + progress * 0.18,
                          ),
                          blurRadius: isActive ? 12 : 7,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text(
            '${_activeDrawColor.label} • 2 / 3 / 4 fingers',
            style: GoogleFonts.inter(
              color: Colors.white.withOpacity(0.65),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel() {
    return SizedBox(
      height: 110,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          widthFactor: 0.97,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  color: _PortalTokens.dockGlass,
                  border: Border.all(color: _PortalTokens.dockStroke, width: 1),
                  boxShadow: const [
                    BoxShadow(
                      color: _PortalTokens.dockShadow,
                      blurRadius: 22,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Row(
                        children: [
                          Expanded(
                            child: _ToolBubbleButton(
                              icon: Icons.edit_rounded,
                              label: 'Draw',
                              selected: _touchTool == _TouchTool.draw,
                              onTap: () {
                                setState(() {
                                  _touchTool = _TouchTool.draw;
                                  _showPalette = false;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ToolBubbleButton(
                              icon: Icons.palette_rounded,
                              label: 'Color',
                              selected: _showPalette,
                              onTap: () {
                                setState(() {
                                  _showPalette = !_showPalette;
                                  _touchTool = _TouchTool.draw;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ToolBubbleButton(
                              icon: Icons.cleaning_services_rounded,
                              label: 'Erase',
                              selected: _touchTool == _TouchTool.erase,
                              onTap: () {
                                setState(() {
                                  _touchTool = _TouchTool.erase;
                                  _showPalette = false;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 5,
                      child: _MagicActionStripButton(
                        enabled: _hasDrawing && !_isTransforming,
                        pulse: _ctaPulseCtrl,
                        onTap: _hasDrawing && !_isTransforming
                            ? _bringToLife
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _scheduleCanvasRectUpdate();
    final enchantProgress = _isTransforming ? _enchantCtrl.value : 0.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          _MagicBackground(starAnim: _starCtrl),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final whiteboardHeight = max(
                    0.0,
                    constraints.maxHeight * 0.90,
                  );
                  final controlsHeight = max(
                    0.0,
                    constraints.maxHeight - whiteboardHeight,
                  );

                  return Column(
                    children: [
                      SizedBox(
                        height: whiteboardHeight,
                        child: Hero(
                          tag: 'magic_canvas',
                          // Show the canvas surface expanding during flight so
                          // the reveal-delayed destination doesn't leave a void
                          flightShuttleBuilder: (_, __, ___, ____, _____) {
                            return Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(34),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    _PortalTokens.portalFrameA,
                                    _PortalTokens.portalFrameB,
                                  ],
                                ),
                                border: Border.all(
                                  color: _PortalTokens.portalStroke.withOpacity(0.55),
                                  width: 1.4,
                                ),
                              ),
                              padding: const EdgeInsets.all(6),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(28),
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        _PortalTokens.canvasPaperTop,
                                        _PortalTokens.canvasPaperBottom,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                          child: _buildCanvasArea(enchantProgress),
                        ),
                      ),
                      SizedBox(
                        height: controlsHeight,
                        child: Center(child: _buildBottomPanel()),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          // ── Orson idle-peek companion ─────────────────────────────────────
          // Sits outside the canvas GestureDetector; IgnorePointer ensures
          // it never intercepts drawing touches.
          ListenableBuilder(
            listenable: _characterController,
            builder: (context, _) => OrsonPeekOverlay(
              controller: _characterController,
              isVisible: _characterController.isVisible,
            ),
          ),
        ],
      ),
    );
  }
}

enum InputMode { hand, touch }

enum _GestureMode { idle, drawing, moving, erasing, colorMode }

enum _TouchTool { draw, erase }

extension _GestureModeX on _GestureMode {
  String get label => const {
    _GestureMode.idle: 'Idle',
    _GestureMode.drawing: 'Draw',
    _GestureMode.moving: 'Move',
    _GestureMode.erasing: 'Erase',
    _GestureMode.colorMode: 'Color',
  }[this]!;

  String get hint => const {
    _GestureMode.idle: 'Closed fist or color pose',
    _GestureMode.drawing: 'Index finger only',
    _GestureMode.moving: 'Pinch to move last shape',
    _GestureMode.erasing: 'Open hand (thumb out) erase',
    _GestureMode.colorMode: '1–4 fingers • hold to confirm',
  }[this]!;

  IconData get icon => const {
    _GestureMode.idle: Icons.pan_tool_alt_rounded,
    _GestureMode.drawing: Icons.edit_rounded,
    _GestureMode.moving: Icons.pan_tool_rounded,
    _GestureMode.erasing: Icons.cleaning_services_rounded,
    _GestureMode.colorMode: Icons.color_lens_rounded,
  }[this]!;

  Color get accentColor => {
    _GestureMode.idle: const Color(0xFFA892FF),
    _GestureMode.drawing: _DrawColor.blue.strokeColor,
    _GestureMode.moving: const Color(0xFF9C86FF),
    _GestureMode.erasing: _DrawColor.yellow.strokeColor,
    _GestureMode.colorMode: _DrawColor.red.strokeColor,
  }[this]!;
}

class _DrawableShape {
  _DrawableShape({required List<Offset?> points, this.color = _DrawColor.blue})
    : points = List.from(points);

  final List<Offset?> points;
  final _DrawColor color;
  Offset offset = Offset.zero;

  Offset get center {
    final pts = points.whereType<Offset>().toList();
    if (pts.isEmpty) return Offset.zero;

    double sumX = 0;
    double sumY = 0;
    for (final point in pts) {
      sumX += point.dx;
      sumY += point.dy;
    }
    return Offset(sumX / pts.length, sumY / pts.length) + offset;
  }

  _DrawableShape copy() {
    return _DrawableShape(points: List.from(points), color: color)
      ..offset = offset;
  }
}

class _DrawingSnapshot {
  const _DrawingSnapshot({required this.shapes});
  final List<_DrawableShape> shapes;
}

class _TransformSpark {
  const _TransformSpark({
    required this.anchor,
    required this.drift,
    required this.size,
    required this.seed,
    required this.color,
  });

  final Offset anchor;
  final Offset drift;
  final double size;
  final double seed;
  final Color color;
}

class _DrawingParticle {
  _DrawingParticle({
    required this.position,
    required this.velocity,
    required this.lifetime,
    required this.size,
    required this.color,
  });

  Offset position;
  Offset velocity;
  final double lifetime;
  final double size;
  final Color color;
  double age = 0;
}

class _MagicBackground extends StatelessWidget {
  const _MagicBackground({required this.starAnim});
  final Animation<double> starAnim;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _PortalTokens.nightTop,
                _PortalTokens.nightMid,
                Color(0xFF1F1762),
                _PortalTokens.nightBottom,
                Color(0xFF6A5EC0),
              ],
              stops: [0.0, 0.30, 0.55, 0.82, 1.0],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _PortalTokens.cyanGlow.withOpacity(0.06),
                Colors.transparent,
                _PortalTokens.goldSpark.withOpacity(0.05),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
        Positioned(
          top: -140,
          left: -70,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _PortalTokens.cyanGlow.withOpacity(0.11),
              boxShadow: [
                BoxShadow(
                  color: _PortalTokens.cyanGlow.withOpacity(0.28),
                  blurRadius: 140,
                  spreadRadius: 35,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -140,
          right: -50,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _PortalTokens.goldSpark.withOpacity(0.09),
              boxShadow: [
                BoxShadow(
                  color: _PortalTokens.goldSpark.withOpacity(0.22),
                  blurRadius: 130,
                  spreadRadius: 26,
                ),
              ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: starAnim,
          builder: (context, _) {
            return Stack(
              children: [
                CustomPaint(
                  painter: _StarFieldPainter(progress: starAnim.value),
                  child: const SizedBox.expand(),
                ),
                CustomPaint(
                  painter: _CosmicDustPainter(progress: starAnim.value),
                  child: const SizedBox.expand(),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StarFieldPainter extends CustomPainter {
  _StarFieldPainter({required this.progress});
  final double progress;

  static const List<List<double>> _stars = [
    [0.09, 0.10, 2.6, 0.00],
    [0.22, 0.16, 1.6, 0.18],
    [0.38, 0.08, 2.0, 0.35],
    [0.54, 0.14, 1.8, 0.52],
    [0.70, 0.09, 2.7, 0.67],
    [0.86, 0.18, 1.7, 0.85],
    [0.12, 0.33, 1.8, 0.24],
    [0.30, 0.28, 2.2, 0.40],
    [0.48, 0.36, 1.6, 0.58],
    [0.66, 0.30, 2.1, 0.73],
    [0.84, 0.38, 1.5, 0.91],
    [0.06, 0.55, 2.0, 0.12],
    [0.25, 0.62, 1.6, 0.33],
    [0.43, 0.58, 2.4, 0.48],
    [0.61, 0.68, 1.5, 0.63],
    [0.79, 0.60, 2.1, 0.78],
    [0.92, 0.72, 1.8, 0.95],
    [0.16, 0.84, 2.5, 0.21],
    [0.36, 0.90, 1.7, 0.45],
    [0.58, 0.88, 2.0, 0.62],
    [0.76, 0.92, 1.6, 0.80],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final star in _stars) {
      final x = star[0] * size.width;
      final y = star[1] * size.height;
      final radius = star[2];
      final phase = star[3];
      final pulse = 0.4 + 0.6 * ((sin((progress + phase) * 2 * pi) + 1) * 0.5);
      final tint = phase > 0.6
          ? _PortalTokens.goldSpark
          : _PortalTokens.cyanSoft;

      final paint = Paint()
        ..color = Color.lerp(
          Colors.white,
          tint,
          0.35,
        )!.withOpacity(0.08 + 0.34 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);

      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StarFieldPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _CosmicDustPainter extends CustomPainter {
  _CosmicDustPainter({required this.progress});
  final double progress;

  static const List<List<double>> _motes = [
    [0.16, 0.22, 22, 0.0],
    [0.34, 0.30, 16, 0.2],
    [0.61, 0.26, 18, 0.4],
    [0.80, 0.38, 14, 0.6],
    [0.22, 0.60, 20, 0.15],
    [0.47, 0.74, 17, 0.32],
    [0.73, 0.68, 21, 0.52],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < _motes.length; i++) {
      final mote = _motes[i];
      final px = mote[0];
      final py = mote[1];
      final radius = mote[2];
      final phase = mote[3];

      final bob = sin((progress + phase) * 2 * pi) * 8;
      final center = Offset(px * size.width, py * size.height + bob);
      final tint = i.isEven ? _PortalTokens.cyanGlow : _PortalTokens.goldSpark;

      final paint = Paint()
        ..color = tint.withOpacity(0.055)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28);

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CosmicDustPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _SettlePainter extends CustomPainter {
  _SettlePainter({required this.progress});
  final double progress; // 0→1, single shot (700ms — absorbs afterglow + settle)

  // Eight fixed spark seeds — first 3 are the old afterglow positions, rest settle
  static const _sparks = [
    Offset(0.36, 0.20),
    Offset(0.64, 0.32),
    Offset(0.50, 0.52),
    Offset(0.20, 0.30),
    Offset(0.45, 0.15),
    Offset(0.70, 0.45),
    Offset(0.30, 0.65),
    Offset(0.80, 0.25),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // easeOut curve produces the "slowdown" feel — motion decelerates to rest
    final t = Curves.easeOut.transform(progress);
    final fade = 1.0 - t; // opacity envelope: full at start, zero at end

    // Soft ambient glow that dims to nothing as content settles
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.75,
          colors: [
            AppTheme.accentAmber.withOpacity((0.08 * fade).clamp(0.0, 1.0)),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // Ambient sparkles — each drifts up 16 px then fades; easeOut slows them
    final sparkPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = AppTheme.accentAmber.withOpacity(0.55 * fade);
    for (final s in _sparks) {
      canvas.drawCircle(
        Offset(size.width * s.dx, size.height * s.dy - t * 16.0),
        1.8,
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_SettlePainter old) => old.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────

class _CanvasSparklePainter extends CustomPainter {
  _CanvasSparklePainter({required this.progress});
  final double progress;

  static const List<List<double>> _sparkleAnchors = [
    [0.08, 0.12, 1.6, 0.05],
    [0.14, 0.84, 1.4, 0.22],
    [0.24, 0.08, 1.1, 0.40],
    [0.76, 0.10, 1.5, 0.58],
    [0.88, 0.22, 1.3, 0.76],
    [0.90, 0.72, 1.6, 0.90],
    [0.16, 0.50, 1.1, 0.35],
    [0.82, 0.48, 1.2, 0.67],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final core = Paint()..style = PaintingStyle.fill;
    final glow = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);

    for (final entry in _sparkleAnchors) {
      final x = entry[0] * size.width;
      final y = entry[1] * size.height;
      final radius = entry[2];
      final phase = entry[3];
      final pulse = 0.5 + 0.5 * sin((progress + phase) * 2 * pi);
      final opacity = 0.05 + 0.15 * pulse;
      final tint = phase > 0.55
          ? _PortalTokens.goldSpark
          : _PortalTokens.cyanGlow;

      glow.color = tint.withOpacity(opacity * 0.45);
      core.color = Color.lerp(Colors.white, tint, 0.35)!.withOpacity(opacity);

      canvas.drawCircle(Offset(x, y), radius * 2.6, glow);
      canvas.drawCircle(Offset(x, y), radius, core);
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasSparklePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _PortalBorderSparkPainter extends CustomPainter {
  _PortalBorderSparkPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4);
    final core = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < 14; i++) {
      final t = i / 14;
      final angle = (progress * 2 * pi) + (t * 2 * pi);
      final edgeX = (0.5 + cos(angle) * 0.47) * size.width;
      final edgeY = (0.5 + sin(angle) * 0.47) * size.height;
      final blink = 0.35 + 0.65 * ((sin(progress * 6 * pi + i) + 1) * 0.5);
      final tint = i.isEven ? _PortalTokens.cyanGlow : _PortalTokens.goldSpark;

      glow.color = tint.withOpacity(0.14 * blink);
      core.color = Color.lerp(
        Colors.white,
        tint,
        0.5,
      )!.withOpacity(0.42 * blink);

      canvas.drawCircle(Offset(edgeX, edgeY), 4.4, glow);
      canvas.drawCircle(Offset(edgeX, edgeY), 1.35, core);
    }
  }

  @override
  bool shouldRepaint(covariant _PortalBorderSparkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _SketchCanvasPainter extends CustomPainter {
  _SketchCanvasPainter({
    required this.shapes,
    required this.activeStroke,
    required this.landmarks,
    required this.drawColor,
    required this.gestureMode,
    required this.enchantProgress,
    required this.transformSparks,
    required this.drawParticles,
    this.selectedShape,
    this.eraseCenter,
    this.eraseRadius = 0,
  });

  final List<_DrawableShape> shapes;
  final List<Offset?> activeStroke;
  final List<Offset> landmarks;
  final _DrawableShape? selectedShape;
  final _DrawColor drawColor;
  final _GestureMode gestureMode;
  final Offset? eraseCenter;
  final double eraseRadius;
  final double enchantProgress;
  final List<_TransformSpark> transformSparks;
  final List<_DrawingParticle> drawParticles;

  static const List<List<int>> _connections = [
    [0, 1],
    [1, 2],
    [2, 3],
    [3, 4],
    [0, 5],
    [5, 6],
    [6, 7],
    [7, 8],
    [0, 9],
    [9, 10],
    [10, 11],
    [11, 12],
    [0, 13],
    [13, 14],
    [14, 15],
    [15, 16],
    [0, 17],
    [17, 18],
    [18, 19],
    [19, 20],
  ];

  static final Paint _strokeGlow = Paint()
    ..strokeWidth = 10
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

  static final Paint _strokeCore = Paint()
    ..strokeWidth = 4.2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  static final Paint _selectionPaint = Paint()
    ..color = const Color(0xFFA47DFF).withOpacity(0.40)
    ..strokeWidth = 12
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

  static final Paint _eraseBrush = Paint()..style = PaintingStyle.fill;
  static final Paint _eraseBorder = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  static final Paint _tipGlow = Paint()
    ..style = PaintingStyle.fill
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

  static final Paint _tipCore = Paint()..style = PaintingStyle.fill;

  static final Paint _bonePaint = Paint()
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  static final Paint _jointPaint = Paint()..style = PaintingStyle.fill;

  static final Paint _transformGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);

  static final Paint _sparkGlow = Paint()
    ..style = PaintingStyle.fill
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

  static final Paint _sparkCore = Paint()..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    _drawCompletedShapes(canvas);
    _drawActiveStroke(canvas);
    _drawDrawingParticles(canvas);

    if (enchantProgress > 0) {
      _drawEnchantGlow(canvas);
      _drawTransformSparks(canvas);
    }

    if (eraseCenter != null) {
      _drawEraseBrush(canvas);
    }

    if (landmarks.length == 21) {
      _drawHandSkeleton(canvas);
      if (gestureMode == _GestureMode.drawing) {
        _drawFingertipCursor(canvas);
      }
    }
  }

  void _renderPath(Canvas canvas, List<Offset?> points, Paint paint) {
    final path = Path();
    bool lifted = true;
    for (final point in points) {
      if (point == null) {
        lifted = true;
        continue;
      }
      if (lifted) {
        path.moveTo(point.dx, point.dy);
        lifted = false;
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  void _drawCompletedShapes(Canvas canvas) {
    // Phase 3 (0.75→1.0): strokes dissolve into sparks
    final strokeOpacity = enchantProgress > 0.75
        ? 1.0 - ((enchantProgress - 0.75) / 0.25).clamp(0.0, 1.0)
        : 1.0;

    for (final shape in shapes) {
      canvas.save();
      canvas.translate(shape.offset.dx, shape.offset.dy);

      if (shape == selectedShape) {
        _selectionPaint.color = const Color(0xFFA47DFF).withOpacity(0.40 * strokeOpacity);
        _renderPath(canvas, shape.points, _selectionPaint);
      }

      _strokeCore.color = shape.color.strokeColor.withOpacity(strokeOpacity);
      _strokeGlow.color = shape.color.glowColor.withOpacity(strokeOpacity);
      _renderPath(canvas, shape.points, _strokeGlow);
      _renderPath(canvas, shape.points, _strokeCore);
      canvas.restore();
    }
  }

  void _drawActiveStroke(Canvas canvas) {
    if (activeStroke.isEmpty) return;
    _strokeCore.color = drawColor.strokeColor;
    _strokeGlow.color = drawColor.glowColor;
    _renderPath(canvas, activeStroke, _strokeGlow);
    _renderPath(canvas, activeStroke, _strokeCore);
  }

  void _drawDrawingParticles(Canvas canvas) {
    if (drawParticles.isEmpty) return;

    for (final particle in drawParticles) {
      final t = (particle.age / particle.lifetime).clamp(0.0, 1.0);
      final opacity = (1 - t) * 0.95;
      final radius = particle.size * (1 - t * 0.3);

      _sparkGlow.color = particle.color.withOpacity(opacity * 0.32);
      _sparkCore.color = particle.color.withOpacity(opacity);
      canvas.drawCircle(particle.position, radius * 2.5, _sparkGlow);
      canvas.drawCircle(particle.position, radius, _sparkCore);
    }
  }

  void _drawEnchantGlow(Canvas canvas) {
    // Phase 1 (0.0→0.40): strokes glow gold, electricity pulse grows
    // Phase 2 (0.40→0.75): glow holds while sparks emerge
    // Phase 3 (0.75→1.0): glow fades with strokes
    final phase1 = (enchantProgress / 0.40).clamp(0.0, 1.0);
    final phase3Fade = enchantProgress > 0.75
        ? 1.0 - ((enchantProgress - 0.75) / 0.25).clamp(0.0, 1.0)
        : 1.0;
    final glowIntensity = phase1 * phase3Fade;

    if (glowIntensity < 0.01) return;

    // Gold glow overlay on strokes
    final pulse = 0.5 + 0.5 * sin(enchantProgress * pi * 5);
    _transformGlow
      ..strokeWidth = 10 + pulse * 6
      ..color = _PortalTokens.goldSpark.withOpacity(
          (0.08 + 0.32 * glowIntensity * (0.7 + 0.3 * pulse)).clamp(0.0, 1.0));

    for (final shape in shapes) {
      canvas.save();
      canvas.translate(shape.offset.dx, shape.offset.dy);
      _renderPath(canvas, shape.points, _transformGlow);
      canvas.restore();
    }

    if (activeStroke.isNotEmpty) {
      _renderPath(canvas, activeStroke, _transformGlow);
    }

    // Phase 1 only: electricity pulse dot traveling along each stroke
    if (enchantProgress < 0.40 && phase1 > 0.05) {
      final dotPaint = Paint()
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      for (final shape in shapes) {
        final path = Path();
        bool lifted = true;
        for (final point in shape.points) {
          final wp = point == null ? null : point + shape.offset;
          if (wp == null) { lifted = true; continue; }
          if (lifted) { path.moveTo(wp.dx, wp.dy); lifted = false; }
          else { path.lineTo(wp.dx, wp.dy); }
        }
        for (final metric in path.computeMetrics()) {
          if (metric.length < 1) continue;
          final pos = metric.getTangentForOffset(phase1 * metric.length);
          if (pos == null) continue;
          dotPaint.color = Colors.white.withOpacity(0.75 * phase1);
          canvas.drawCircle(pos.position, 4.5, dotPaint);
        }
      }
    }
  }

  void _drawTransformSparks(Canvas canvas) {
    // Sparks only appear during phase 2+ (enchantProgress ≥ 0.40)
    if (enchantProgress < 0.40 || transformSparks.isEmpty) return;

    // How far sparks have drifted from their anchors (0 at phase start → 1 at 0.75)
    final appear = ((enchantProgress - 0.40) / 0.35).clamp(0.0, 1.0);
    // Phase 3 fade: sparks dissolve together with strokes
    final dissolveAlpha = enchantProgress > 0.75
        ? 1.0 - ((enchantProgress - 0.75) / 0.25).clamp(0.0, 1.0)
        : 1.0;

    for (final spark in transformSparks) {
      final localPulse =
          0.5 + 0.5 * sin((enchantProgress + spark.seed) * pi * 8);
      final opacity = appear * dissolveAlpha * (0.25 + 0.75 * localPulse);
      final radius = spark.size * (0.85 + 0.55 * localPulse);
      final position = spark.anchor + spark.drift * appear;

      _sparkGlow.color = spark.color.withOpacity(opacity * 0.40);
      _sparkCore.color = Colors.white.withOpacity(opacity);

      canvas.drawCircle(position, radius * 2.5, _sparkGlow);
      canvas.drawCircle(position, radius, _sparkCore);
    }
  }

  void _drawEraseBrush(Canvas canvas) {
    final center = eraseCenter!;
    _eraseBrush.color = const Color(0xFF6A4DB8).withOpacity(0.12);
    _eraseBorder.color = const Color(0xFF6A4DB8).withOpacity(0.52);
    canvas.drawCircle(center, eraseRadius, _eraseBrush);
    canvas.drawCircle(center, eraseRadius, _eraseBorder);
  }

  void _drawFingertipCursor(Canvas canvas) {
    final tip = landmarks[8];
    _tipGlow.color = const Color(0xFF8F7DFF).withOpacity(0.28);
    _tipCore.color = const Color(0xFF7A63D8).withOpacity(0.92);

    canvas.drawCircle(tip, 16, _tipGlow);
    canvas.drawCircle(tip, 8, _tipCore);
    canvas.drawCircle(tip, 2.8, Paint()..color = Colors.white.withOpacity(0.9));
  }

  void _drawHandSkeleton(Canvas canvas) {
    _bonePaint.color = const Color(0xFFA892FF).withOpacity(0.70);
    _jointPaint.color = const Color(0xFFC1B0FF).withOpacity(0.85);

    for (final connection in _connections) {
      canvas.drawLine(
        landmarks[connection[0]],
        landmarks[connection[1]],
        _bonePaint,
      );
    }

    for (int i = 0; i < landmarks.length; i++) {
      if (i == 8) continue;
      canvas.drawCircle(landmarks[i], 3.3, _jointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SketchCanvasPainter oldDelegate) => true;
}

class _BubbleIconButton extends StatefulWidget {
  const _BubbleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_BubbleIconButton> createState() => _BubbleIconButtonState();
}

class _BubbleIconButtonState extends State<_BubbleIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1,
        duration: _pressed
            ? const Duration(milliseconds: 80)
            : const Duration(milliseconds: 260),
        curve: _pressed ? Curves.easeIn : Curves.easeOutBack,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF352D8A), Color(0xFF1F1762)],
            ),
            border: Border.all(
              color: Colors.white.withOpacity(0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: _PortalTokens.cyanGlow.withOpacity(0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(widget.icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _ToolBubbleButton extends StatefulWidget {
  const _ToolBubbleButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ToolBubbleButton> createState() => _ToolBubbleButtonState();
}

class _ToolBubbleButtonState extends State<_ToolBubbleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final highlight = widget.selected;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: _pressed
            ? const Duration(milliseconds: 80)
            : const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: highlight
                  ? const [Color(0xFF4F46E5), Color(0xFF4338CA)]
                  : const [Color(0xFF352D8A), Color(0xFF1F1762)],
            ),
            border: Border.all(
              color: Colors.white.withOpacity(highlight ? 0.40 : 0.18),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (highlight
                            ? _PortalTokens.cyanGlow
                            : const Color(0xFF1E1638))
                        .withOpacity(0.45),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: Colors.white, size: 19),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorBubbleButton extends StatefulWidget {
  const _ColorBubbleButton({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final _DrawColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ColorBubbleButton> createState() => _ColorBubbleButtonState();
}

class _ColorBubbleButtonState extends State<_ColorBubbleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.9 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: widget.selected ? 42 : 34,
          height: widget.selected ? 42 : 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.bubbleColor,
            border: Border.all(
              color: widget.selected ? Colors.white : Colors.transparent,
              width: 2.4,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.color.strokeColor.withOpacity(0.65),
                blurRadius: widget.selected ? 14 : 8,
                spreadRadius: widget.selected ? 2 : 0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MagicActionStripButton extends StatefulWidget {
  const _MagicActionStripButton({
    required this.enabled,
    required this.pulse,
    required this.onTap,
  });

  final bool enabled;
  final Animation<double> pulse;
  final VoidCallback? onTap;

  @override
  State<_MagicActionStripButton> createState() =>
      _MagicActionStripButtonState();
}

class _MagicActionStripButtonState extends State<_MagicActionStripButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _burstCtrl;

  @override
  void initState() {
    super.initState();
    _burstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _burstCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canTap = widget.enabled && widget.onTap != null;

    return AnimatedBuilder(
      animation: widget.pulse,
      builder: (context, child) {
        final pulse = canTap
            ? 1 + 0.012 * sin(widget.pulse.value * 2 * pi)
            : 1.0;
        return Transform.scale(scale: pulse, child: child);
      },
      child: GestureDetector(
        onTapDown: canTap ? (_) => setState(() => _pressed = true) : null,
        onTapUp: canTap
            ? (_) {
                setState(() => _pressed = false);
                _burstCtrl.forward(from: 0);
                widget.onTap?.call();
              }
            : null,
        onTapCancel: canTap ? () => setState(() => _pressed = false) : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Opacity(
            opacity: canTap ? 1 : 0.55,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _burstCtrl,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _ActionBurstPainter(
                            progress: _burstCtrl.value,
                            active: canTap,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Container(
                  height: 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.ctaGold,
                        AppTheme.ctaAmber,
                        AppTheme.ctaBurnt,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.58),
                      width: 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55FFB84D), // amber bloom
                        blurRadius: 16,
                        spreadRadius: 1,
                        offset: Offset(0, 5),
                      ),
                      BoxShadow(
                        color: Color(0x303030AA), // purple depth
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Bring To Life',
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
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
    );
  }
}

class _ActionBurstPainter extends CustomPainter {
  _ActionBurstPainter({required this.progress, required this.active});
  final double progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    if (!active || progress <= 0) return;

    final t = Curves.easeOutCubic.transform(progress);
    final center = Offset(size.width / 2, size.height / 2);

    final glow = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
      ..color = _PortalTokens.cyanGlow.withOpacity((1 - t) * 0.10);

    canvas.drawCircle(center, 18 + t * 22, glow);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 - (t * 1.2)
      ..color = _PortalTokens.goldSpark.withOpacity((1 - t) * 0.48);

    final ring2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 - (t * 1.0)
      ..color = _PortalTokens.cyanSoft.withOpacity((1 - t) * 0.42);

    canvas.drawCircle(center, 14 + t * 26, ring);
    canvas.drawCircle(center, 10 + t * 20, ring2);
  }

  @override
  bool shouldRepaint(covariant _ActionBurstPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.active != active;
  }
}

class _MagicActionButton extends StatefulWidget {
  const _MagicActionButton({
    required this.label,
    required this.subtitle,
    required this.enabled,
    required this.pulse,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool enabled;
  final Animation<double> pulse;
  final VoidCallback? onTap;

  @override
  State<_MagicActionButton> createState() => _MagicActionButtonState();
}

class _MagicActionButtonState extends State<_MagicActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final canTap = widget.enabled && widget.onTap != null;

    return AnimatedBuilder(
      animation: widget.pulse,
      builder: (context, child) {
        final pulse = canTap
            ? 1 + 0.018 * sin(widget.pulse.value * 2 * pi)
            : 1.0;
        return Transform.scale(scale: pulse, child: child);
      },
      child: GestureDetector(
        onTapDown: canTap ? (_) => setState(() => _pressed = true) : null,
        onTapUp: canTap
            ? (_) {
                setState(() => _pressed = false);
                widget.onTap?.call();
              }
            : null,
        onTapCancel: canTap ? () => setState(() => _pressed = false) : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: Opacity(
            opacity: canTap ? 1 : 0.55,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFE07A),
                    Color(0xFFFFAA28),
                    Color(0xFFE07800),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withOpacity(0.50),
                  width: 1.1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFB84D).withOpacity(0.45),
                    blurRadius: 26,
                    spreadRadius: 1,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                      SizedBox(width: 6),
                      Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.92),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HandMagicHint extends StatelessWidget {
  const _HandMagicHint({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    final bob = sin(progress * 2 * pi) * 5;
    final pulse = 0.55 + 0.45 * sin(progress * 2 * pi);

    return Center(
      child: Transform.translate(
        offset: Offset(0, bob),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 118 + pulse * 12,
                    height: 118 + pulse * 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF8A6EEA).withOpacity(0.55),
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFB89CFF).withOpacity(0.32),
                          blurRadius: 26,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE9E0FF).withOpacity(0.72),
                    ),
                    child: const Icon(
                      Icons.front_hand_rounded,
                      color: Color(0xFF6D4CC6),
                      size: 42,
                    ),
                  ),
                  ...List.generate(8, (index) {
                    final angle = (index / 8) * 2 * pi + progress * 2 * pi;
                    final radius = 58 + 6 * sin(progress * 2 * pi + index);
                    final dx = cos(angle) * radius;
                    final dy = sin(angle) * radius;
                    final dotPulse =
                        0.35 +
                        0.65 * ((sin(progress * 2 * pi + index) + 1) / 2);
                    return Positioned(
                      left: 75 + dx,
                      top: 75 + dy,
                      child: Container(
                        width: 5 + dotPulse * 2,
                        height: 5 + dotPulse * 2,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(
                            0.45 + dotPulse * 0.35,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'High five me!',
              style: TextStyle(
                color: Color(0xFF6D4CC6),
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Put your hand here to start the magic',
              style: TextStyle(
                color: const Color(0xFF7E67BF).withOpacity(0.85),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MagicResultScreen extends StatefulWidget {
  const _MagicResultScreen({
    required this.snapshot,
    required this.prompt,
    this.imageFuture,
    this.isFreeMode = false,
  });

  final _DrawingSnapshot snapshot;
  final String? prompt;
  final Future<String?>? imageFuture;
  final bool isFreeMode;

  @override
  State<_MagicResultScreen> createState() => _MagicResultScreenState();
}

class _MagicResultScreenState extends State<_MagicResultScreen>
    with TickerProviderStateMixin {
  late final AnimationController _bgCtrl;
  late final AnimationController _revealCtrl;
  late final AnimationController _flashFadeCtrl;
  late final AnimationController _settleCtrl;
  late final AnimationController _promptFadeCtrl;
  late final AnimationController _promptPulseCtrl;
  late final AnimationController _imageRevealCtrl;
  late final AnimationController _confettiCtrl;
  String? _magicImageB64;
  List<_ConfettiParticle> _confettiParticles = [];

  static const _brewingMessages = [
    '\u{1F52E} Casting the spell…',
    '\u{1F3A8} Painting your character…',
    '✨ Adding magic sparkles…',
    '\u{1F308} Mixing the colors…',
    '\u{1F4AB} Almost ready…',
  ];
  int _messageIndex = 0;
  Timer? _messageTimer;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _flashFadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..forward();

    _revealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..forward();

    _settleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _revealCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _settleCtrl.forward();
      }
    });

    _promptFadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _promptPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _settleCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _promptFadeCtrl.forward();
        _promptPulseCtrl.repeat(reverse: true);
      }
    });

    _imageRevealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    widget.imageFuture?.then((b64) {
      if (mounted && b64 != null && b64.isNotEmpty) {
        final rng = Random();
        const burstColors = [
          Color(0xFFFF6B6B), Color(0xFFFFD93D), Color(0xFF6BCF7F),
          Color(0xFF4D96FF), Color(0xFFFF9F43), Color(0xFFE056FD),
          Colors.white,
        ];
        setState(() {
          _magicImageB64 = b64;
          _confettiParticles = List.generate(60, (_) {
            final angle = rng.nextDouble() * 2 * pi;
            final speed = 0.15 + rng.nextDouble() * 0.85;
            return _ConfettiParticle(
              dx: cos(angle) * speed,
              dy: sin(angle) * speed,
              size: 3.0 + rng.nextDouble() * 9.0,
              color: burstColors[rng.nextInt(burstColors.length)],
            );
          });
        });
        _imageRevealCtrl.forward();
        _confettiCtrl.forward();
        DailyProgressService().markDrawingDone();
      }
    });

    _messageTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _magicImageB64 != null) {
        _messageTimer?.cancel();
        return;
      }
      setState(() =>
          _messageIndex = (_messageIndex + 1) % _brewingMessages.length);
    });
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _revealCtrl.dispose();
    _flashFadeCtrl.dispose();
    _settleCtrl.dispose();
    _promptFadeCtrl.dispose();
    _promptPulseCtrl.dispose();
    _imageRevealCtrl.dispose();
    _confettiCtrl.dispose();
    _messageTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _MagicBackground(starAnim: _bgCtrl),
          Hero(
            tag: 'magic_canvas',
            child: Material(
              color: Colors.transparent,
              child: AnimatedBuilder(
                animation: _revealCtrl,
                builder: (context, _) {
                  final progress = Curves.easeOutCubic.transform(
                    _revealCtrl.value,
                  );
                  return Transform.scale(
                    scale: 0.96 + progress * 0.04,
                    child: Opacity(
                      opacity: progress,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              _PortalTokens.canvasPaperTop,
                              _PortalTokens.canvasPaperBottom,
                            ],
                          ),
                        ),
                        child: CustomPaint(
                          painter: _PreviewSketchPainter(
                            shapes: widget.snapshot.shapes,
                            magical: true,
                            progress: progress,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // Settle — sparkles drift to stillness, glow dims to nothing
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _settleCtrl,
                builder: (_, __) {
                  if (_settleCtrl.value < 0.01) return const SizedBox.shrink();
                  return CustomPaint(
                    painter: _SettlePainter(progress: _settleCtrl.value),
                    child: const SizedBox.expand(),
                  );
                },
              ),
            ),
          ),
          // "Tap to continue" affordance — appears after all animations settle
          Positioned(
            left: 0,
            right: 0,
            bottom: 94,
            child: AnimatedBuilder(
              animation: Listenable.merge([_promptFadeCtrl, _promptPulseCtrl]),
              builder: (_, __) {
                if (_promptFadeCtrl.value < 0.01) return const SizedBox.shrink();
                final fade = _promptFadeCtrl.value;
                final pulse = _promptPulseCtrl.value; // 0→1→0 (reverse)
                // Hide the skip button once the AI image is revealed
                if (_magicImageB64 != null) return const SizedBox.shrink();
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).push(
                      PageRouteBuilder<void>(
                        transitionDuration: const Duration(milliseconds: 400),
                        reverseTransitionDuration: Duration.zero,
                        transitionsBuilder: (_, animation, __, child) {
                          return FadeTransition(opacity: animation, child: child);
                        },
                        pageBuilder: (_, __, ___) =>
                            _DrawingCompletionScreen(isFreeMode: widget.isFreeMode),
                      ),
                    );
                  },
                  child: Center(
                    child: Opacity(
                      opacity: fade * 0.6,
                      child: Text(
                        'Skip',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.55 + pulse * 0.15),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // "Magic is brewing" pill — visible after animations settle, while AI is generating
          Positioned(
            left: 30,
            right: 30,
            bottom: 110,
            child: AnimatedBuilder(
              animation: Listenable.merge([_settleCtrl, _promptPulseCtrl]),
              builder: (_, __) {
                if (_settleCtrl.value < 0.9 || _magicImageB64 != null) {
                  return const SizedBox.shrink();
                }
                final pulse = _promptPulseCtrl.value;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Rotating message with slide-up + fade transition
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 550),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.5),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: anim,
                            curve: Curves.easeOut,
                          )),
                          child: child,
                        ),
                      ),
                      child: Text(
                        _brewingMessages[_messageIndex],
                        key: ValueKey(_messageIndex),
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withOpacity(0.82 + pulse * 0.18),
                          letterSpacing: 0.2,
                          shadows: [
                            Shadow(
                              color: const Color(0xFF7C4DFF).withOpacity(0.55),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Three bouncing dots staggered by 1/3 period
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        final phase = (_promptPulseCtrl.value + i / 3.0) % 1.0;
                        final bounce = sin(phase * pi).clamp(0.0, 1.0);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Transform.translate(
                            offset: Offset(0, -8 * bounce),
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.accentAmber
                                    .withOpacity(0.4 + bounce * 0.6),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.accentAmber
                                        .withOpacity(0.3 * bounce),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),

          // AI image reveal — cinematic full-screen overlay
          if (_magicImageB64 != null)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _imageRevealCtrl,
                builder: (_, __) {
                  final tFade = CurvedAnimation(
                    parent: _imageRevealCtrl,
                    curve: Curves.easeOutCubic,
                  ).value;
                  final tScale = Curves.elasticOut
                      .transform(_imageRevealCtrl.value)
                      .clamp(0.0, 1.15);
                  return Opacity(
                    opacity: tFade.clamp(0.0, 1.0),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final imgSize = constraints.maxWidth * 0.88;
                        return DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF0D0620), Color(0xFF080414)],
                            ),
                          ),
                          child: Stack(
                            children: [
                              // Confetti burst — only active for 2.8 s after reveal
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: AnimatedBuilder(
                                    animation: _confettiCtrl,
                                    builder: (_, __) => CustomPaint(
                                      painter: _ConfettiPainter(
                                        progress: _confettiCtrl.value,
                                        particles: _confettiParticles,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Main column
                              SafeArea(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _DrawingStaggeredStars(
                                        parentCtrl: _imageRevealCtrl),
                                    const SizedBox(height: 10),
                                    Text(
                                      '✨ Your Drawing Came to Life!',
                                      style: GoogleFonts.nunito(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                        shadows: const [
                                          Shadow(
                                            color: Color(0xAAFFD07A),
                                            blurRadius: 18,
                                          ),
                                        ],
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    // Full-width image with spinning glow border
                                    Transform.scale(
                                      scale: tScale,
                                      child: SizedBox(
                                        width: imgSize + 6,
                                        height: imgSize + 6,
                                        child: Stack(
                                          children: [
                                            // Spinning rainbow border
                                            AnimatedBuilder(
                                              animation: _bgCtrl,
                                              builder: (_, __) => CustomPaint(
                                                painter:
                                                    _SpinningGlowBorderPainter(
                                                  progress: _bgCtrl.value,
                                                ),
                                                child: const SizedBox.expand(),
                                              ),
                                            ),
                                            // AI image
                                            Positioned.fill(
                                              child: Padding(
                                                padding: const EdgeInsets.all(3),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                  child: Image.memory(
                                                    base64Decode(_magicImageB64!),
                                                    fit: BoxFit.cover,
                                                    gaplessPlayback: true,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // "Before" sketch thumbnail
                                            Positioned(
                                              left: 12,
                                              bottom: 12,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 5,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black54,
                                                      borderRadius:
                                                          BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      'Your drawing',
                                                      style: GoogleFonts.nunito(
                                                        fontSize: 9,
                                                        color: Colors.white70,
                                                        fontWeight: FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Container(
                                                    width: 62,
                                                    height: 62,
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(9),
                                                      color: Colors.white,
                                                      border: Border.all(
                                                          color: Colors.white,
                                                          width: 2.5),
                                                      boxShadow: const [
                                                        BoxShadow(
                                                          color: Colors.black38,
                                                          blurRadius: 10,
                                                        ),
                                                      ],
                                                    ),
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(7),
                                                      child: CustomPaint(
                                                        painter:
                                                            _PreviewSketchPainter(
                                                          shapes: widget
                                                              .snapshot.shapes,
                                                          magical: false,
                                                          progress: 1.0,
                                                        ),
                                                        child:
                                                            const SizedBox.expand(),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    // Pulsing gold continue button
                                    GestureDetector(
                                      onTap: () {
                                        HapticFeedback.mediumImpact();
                                        SoundService.instance
                                            .play('StartActivites.wav');
                                        Navigator.of(context).push(
                                          PageRouteBuilder<void>(
                                            transitionDuration: const Duration(
                                                milliseconds: 400),
                                            reverseTransitionDuration:
                                                Duration.zero,
                                            transitionsBuilder:
                                                (_, animation, __, child) =>
                                                    FadeTransition(
                                                      opacity: animation,
                                                      child: child,
                                                    ),
                                            pageBuilder: (_, __, ___) =>
                                                _DrawingCompletionScreen(isFreeMode: widget.isFreeMode),
                                          ),
                                        );
                                      },
                                      child: AnimatedBuilder(
                                        animation: _promptPulseCtrl,
                                        builder: (_, __) {
                                          final p = _promptPulseCtrl.value;
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 34,
                                              vertical: 14,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(32),
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFFFFD07A),
                                                  Color(0xFFFFAA44),
                                                ],
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFFFFD07A)
                                                      .withOpacity(0.3 + p * 0.25),
                                                  blurRadius: 22 + p * 12,
                                                  spreadRadius: p * 2,
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              'Amazing!  Continue →',
                                              style: GoogleFonts.nunito(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFF2D1B00),
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),

          // Entry flash — fades 1→0 so the screen emerges from white
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _flashFadeCtrl,
                builder: (_, __) {
                  final opacity = 1.0 - _flashFadeCtrl.value;
                  if (opacity < 0.01) return const SizedBox.shrink();
                  return ColoredBox(
                    color: Color.fromRGBO(255, 255, 255, opacity),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewSketchPainter extends CustomPainter {
  _PreviewSketchPainter({
    required this.shapes,
    required this.magical,
    required this.progress,
  });

  final List<_DrawableShape> shapes;
  final bool magical;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final allPoints = <Offset>[];
    for (final shape in shapes) {
      for (final point in shape.points) {
        if (point != null) {
          allPoints.add(point + shape.offset);
        }
      }
    }
    if (allPoints.isEmpty) return;

    double minX = allPoints.first.dx;
    double minY = allPoints.first.dy;
    double maxX = allPoints.first.dx;
    double maxY = allPoints.first.dy;

    for (final point in allPoints) {
      if (point.dx < minX) minX = point.dx;
      if (point.dy < minY) minY = point.dy;
      if (point.dx > maxX) maxX = point.dx;
      if (point.dy > maxY) maxY = point.dy;
    }

    final bounds = Rect.fromLTRB(minX, minY, maxX, maxY);
    final safeBounds = Rect.fromLTWH(
      bounds.left,
      bounds.top,
      bounds.width < 1 ? 1 : bounds.width,
      bounds.height < 1 ? 1 : bounds.height,
    );

    const padding = 18.0;
    final target = Rect.fromLTWH(
      padding,
      padding,
      size.width - padding * 2,
      size.height - padding * 2,
    );

    final scale = min(
      target.width / safeBounds.width,
      target.height / safeBounds.height,
    );

    final drawWidth = safeBounds.width * scale;
    final drawHeight = safeBounds.height * scale;
    final shiftX =
        target.left + (target.width - drawWidth) / 2 - safeBounds.left * scale;
    final shiftY =
        target.top + (target.height - drawHeight) / 2 - safeBounds.top * scale;

    final core = Paint()
      ..strokeWidth = magical ? 4.6 : 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final glow = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    final pulse = 0.5 + 0.5 * sin(progress * 2 * pi);

    for (final shape in shapes) {
      final path = Path();
      bool lifted = true;
      for (final rawPoint in shape.points) {
        if (rawPoint == null) {
          lifted = true;
          continue;
        }

        final world = rawPoint + shape.offset;
        final point = Offset(
          world.dx * scale + shiftX,
          world.dy * scale + shiftY,
        );

        if (lifted) {
          path.moveTo(point.dx, point.dy);
          lifted = false;
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }

      if (magical) {
        glow
          ..strokeWidth = 9 + pulse * 3
          ..color = shape.color.strokeColor.withOpacity(0.18 + pulse * 0.22);
        canvas.drawPath(path, glow);
      }

      core.color = magical
          ? Color.lerp(
              shape.color.strokeColor,
              Colors.white,
              0.22 + pulse * 0.15,
            )!
          : shape.color.strokeColor;
      canvas.drawPath(path, core);
    }

    if (magical) {
      final sparklePaint = Paint()..style = PaintingStyle.fill;
      const sparkles = [
        Offset(0.12, 0.18),
        Offset(0.28, 0.12),
        Offset(0.85, 0.22),
        Offset(0.74, 0.76),
        Offset(0.18, 0.82),
        Offset(0.90, 0.58),
      ];

      for (int i = 0; i < sparkles.length; i++) {
        final anchor = sparkles[i];
        final localPulse = 0.5 + 0.5 * sin((progress + i * 0.13) * pi * 2);
        final opacity = 0.25 + 0.45 * localPulse;
        final radius = 1.4 + 1.8 * localPulse;

        sparklePaint.color = Colors.white.withOpacity(opacity);
        canvas.drawCircle(
          Offset(anchor.dx * size.width, anchor.dy * size.height),
          radius,
          sparklePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PreviewSketchPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.magical != magical ||
        oldDelegate.shapes != shapes;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRAWING COMPLETION SCREEN
// Same design language as the story completion screen, adapted for drawing.
// ─────────────────────────────────────────────────────────────────────────────

class _DrawingCompletionScreen extends StatefulWidget {
  const _DrawingCompletionScreen({this.isFreeMode = false});

  final bool isFreeMode;

  @override
  State<_DrawingCompletionScreen> createState() =>
      _DrawingCompletionScreenState();
}

class _DrawingCompletionScreenState extends State<_DrawingCompletionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    SoundService.instance.play('completitionScreen.wav');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _MagicBackground(starAnim: _ctrl),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final t =
                  CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic)
                      .value;
              return Opacity(
                opacity: t,
                child: Transform.scale(
                  scale: 0.88 + 0.12 * t,
                  child: SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _DrawingStaggeredStars(parentCtrl: _ctrl),
                            const SizedBox(height: 28),
                            Text(
                              'Great Job!',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 48,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.1,
                                letterSpacing: 0.8,
                                shadows: const [
                                  Shadow(
                                    color: Color(0xAAFFD07A),
                                    blurRadius: 32,
                                    offset: Offset(0, 5),
                                  ),
                                  Shadow(
                                    color: Color(0x443B1ECE),
                                    blurRadius: 60,
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              widget.isFreeMode
                                  ? 'Your masterpiece is ready!\nKeep creating anytime you want!'
                                  : 'Up next: the sports challenge is waiting for you!',
                              style: GoogleFonts.nunito(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.white80,
                                height: 1.55,
                                letterSpacing: 0.2,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: size.height * 0.06),
                            _DrawingCompletionCta(
                              isFreeMode: widget.isFreeMode,
                              onTap: () {
                                HapticFeedback.mediumImpact();
                                if (widget.isFreeMode) {
                                  Navigator.of(context).popUntil(
                                    (route) => route.isFirst,
                                  );
                                } else {
                                  SoundService.instance.play('StartActivites.wav');
                                  final childId = context
                                      .read<AuthService>()
                                      .childProfile
                                      ?.id ?? '';
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          SportIntroScreen(childId: childId),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AI ART REVEAL — shown in _DrawingCompletionScreen when image arrives
// ─────────────────────────────────────────────────────────────────────────────

class _MagicArtReveal extends StatefulWidget {
  const _MagicArtReveal({super.key, required this.imageB64});
  final String imageB64;

  @override
  State<_MagicArtReveal> createState() => _MagicArtRevealState();
}

class _MagicArtRevealState extends State<_MagicArtReveal>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..forward();
    _scale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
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
      builder: (_, child) => Opacity(
        opacity: _fade.value,
        child: Transform.scale(scale: _scale.value, child: child),
      ),
      child: Column(
        children: [
          Text(
            '🎨 Your magical art!',
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.ctaGold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              base64Decode(widget.imageB64),
              width: 240,
              height: 240,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STAGGERED STARS — three ⭐ with elastic pop-in, staggered by 220ms
// ─────────────────────────────────────────────────────────────────────────────

class _DrawingStaggeredStars extends StatefulWidget {
  final AnimationController parentCtrl;
  const _DrawingStaggeredStars({required this.parentCtrl});

  @override
  State<_DrawingStaggeredStars> createState() => _DrawingStaggeredStarsState();
}

class _DrawingStaggeredStarsState extends State<_DrawingStaggeredStars>
    with TickerProviderStateMixin {
  final List<AnimationController> _ctrls = [];
  final List<Animation<double>> _scales = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 3; i++) {
      final ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 550),
      );
      final scale = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: ctrl, curve: Curves.elasticOut),
      );
      _ctrls.add(ctrl);
      _scales.add(scale);
      Future.delayed(Duration(milliseconds: 180 + i * 220), () {
        if (mounted) ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _scales[i],
          builder: (_, __) => Transform.scale(
            scale: _scales[i].value,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '⭐',
                style: TextStyle(fontSize: 34 + i * 4.0),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CTA BUTTON — gold gradient, shimmer, press scale
// ─────────────────────────────────────────────────────────────────────────────

class _DrawingCompletionCta extends StatefulWidget {
  final VoidCallback onTap;
  final bool isFreeMode;
  const _DrawingCompletionCta({required this.onTap, this.isFreeMode = false});

  @override
  State<_DrawingCompletionCta> createState() => _DrawingCompletionCtaState();
}

class _DrawingCompletionCtaState extends State<_DrawingCompletionCta>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: _pressed
            ? const Duration(milliseconds: 70)
            : const Duration(milliseconds: 400),
        curve: _pressed ? Curves.easeIn : Curves.elasticOut,
        child: AnimatedBuilder(
          animation: _shimmer,
          builder: (_, __) {
            final sx = -1.1 + 2.3 * _shimmer.value;
            return SizedBox(
              height: 77.0,
              child: Stack(
                children: [
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 70,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(38),
                        color: const Color(0xFF7A3D00),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55FFB84D),
                            blurRadius: 36,
                            spreadRadius: 2,
                            offset: Offset(0, 8),
                          ),
                          BoxShadow(
                            color: Color(0x303030AA),
                            blurRadius: 20,
                            spreadRadius: 0,
                            offset: Offset(0, 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 70,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(38),
                      child: Stack(
                        children: [
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(-0.5, -1),
                                end: Alignment(0.5, 1),
                                stops: [0.0, 0.45, 1.0],
                                colors: [
                                  AppTheme.ctaGold,
                                  AppTheme.ctaAmber,
                                  AppTheme.ctaBurnt,
                                ],
                              ),
                            ),
                            child: SizedBox.expand(),
                          ),
                          const Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            height: 20,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x00000000),
                                    Color(0x28000000),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Positioned(
                            top: 7,
                            left: 24,
                            width: 110,
                            height: 10,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(10)),
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xAAFFFFFF),
                                    Color(0x00FFFFFF),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: FractionalTranslation(
                              translation: Offset(sx, 0),
                              child: const FractionallySizedBox(
                                widthFactor: 0.25,
                                alignment: Alignment.centerLeft,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Color(0x00FFFFFF),
                                      Color(0x3DFFFFFF),
                                      Color(0x00FFFFFF),
                                    ]),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.isFreeMode ? '🎨' : '⚽',
                                  style: const TextStyle(fontSize: 28),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  widget.isFreeMode ? 'Back to Home' : "Let's Play!",
                                  style: GoogleFonts.nunito(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF3A1800),
                                    letterSpacing: 0.4,
                                    shadows: const [
                                      Shadow(
                                        color: Color(0x40FFFFFF),
                                        blurRadius: 6,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONFETTI BURST — particle data + painter driven by _confettiCtrl (2.8 s)
// ─────────────────────────────────────────────────────────────────────────────

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.dx,
    required this.dy,
    required this.size,
    required this.color,
  });
  final double dx;
  final double dy;
  final double size;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress, required this.particles});
  final double progress;
  final List<_ConfettiParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || particles.isEmpty) return;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final x = cx + p.dx * progress * size.width * 0.52;
      final y = cy + p.dy * progress * size.height * 0.52
          + 110 * progress * progress;
      final opacity = (1.0 - progress * 0.78).clamp(0.0, 1.0);
      final radius = (p.size * (1.0 - progress * 0.25)).clamp(0.5, 20.0);
      paint.color = p.color.withOpacity(opacity);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────
// SPINNING GLOW BORDER — rainbow gradient that rotates around the AI image
// ─────────────────────────────────────────────────────────────────────────────

class _SpinningGlowBorderPainter extends CustomPainter {
  const _SpinningGlowBorderPainter({required this.progress});
  final double progress;

  static const _colors = [
    Color(0xFFFF6B6B), Color(0xFFFFD93D), Color(0xFF6BCF7F),
    Color(0xFF4D96FF), Color(0xFFE056FD), Color(0xFFFF9F43),
    Color(0xFFFF6B6B),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * 2 * pi);
    canvas.translate(-center.dx, -center.dy);

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3),
      const Radius.circular(20),
    );
    final shader = SweepGradient(colors: _colors)
        .createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpinningGlowBorderPainter old) =>
      old.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────
// STYLE CHOOSER  (modal bottom sheet shown before _bringToLife fires)
// ─────────────────────────────────────────────────────────────────────────────

class _StyleChooserSheet extends StatelessWidget {
  final _DrawStyle? lastUsed;

  const _StyleChooserSheet({this.lastUsed});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_PortalTokens.nightMid, _PortalTokens.nightBottom],
          ),
          border: Border.all(
            color: _PortalTokens.portalStroke.withOpacity(0.40),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: _PortalTokens.cyanGlow.withOpacity(0.32),
              blurRadius: 28,
              spreadRadius: 1,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.28),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Text(
                  'Pick a style',
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(width: 6),
                const Text('✨', style: TextStyle(fontSize: 18)),
                const Spacer(),
                Text(
                  'How should your sketch look?',
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: _DrawStyle.values
                  .map((style) => _StyleCard(
                        style: style,
                        isLastUsed: style == lastUsed,
                        onTap: () => Navigator.of(context).pop(style),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _StyleCard extends StatelessWidget {
  final _DrawStyle style;
  final bool isLastUsed;
  final VoidCallback onTap;

  const _StyleCard({
    required this.style,
    required this.isLastUsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = style.accent;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        splashColor: accent.withOpacity(0.20),
        highlightColor: accent.withOpacity(0.10),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withOpacity(isLastUsed ? 0.28 : 0.18),
                    accent.withOpacity(isLastUsed ? 0.10 : 0.06),
                  ],
                ),
                border: Border.all(
                  color: accent.withOpacity(isLastUsed ? 0.85 : 0.55),
                  width: isLastUsed ? 1.6 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withOpacity(isLastUsed ? 0.34 : 0.20),
                    blurRadius: isLastUsed ? 16 : 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withOpacity(0.22),
                      border: Border.all(
                        color: accent.withOpacity(0.55),
                        width: 1,
                      ),
                    ),
                    child: Image.asset(
                      style.thumbnailAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          style.emoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      style.label,
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isLastUsed)
              Positioned(
                top: -6,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.55),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '★ Last',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
