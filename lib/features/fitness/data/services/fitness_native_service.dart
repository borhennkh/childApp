import 'package:flutter/services.dart';

/// Thin wrapper around the Android EventChannel that streams pose events
/// from the native MediaPipe layer.
///
/// Phase A: only emits poseQuality events.
/// Phase B+: will also emit repCount, stateChanged, validationError, etc.
class FitnessNativeService {
  static const _eventChannel =
      EventChannel('com.smartscreens/fitness_events');

  /// Raw event stream. Each event is a Map with at least a "type" key.
  /// Consumers should filter by type:
  ///   { "type": "poseQuality", "quality": 0.85 }
  Stream<Map<String, dynamic>> get eventStream =>
      _eventChannel
          .receiveBroadcastStream()
          .map((raw) => Map<String, dynamic>.from(raw as Map));
}
