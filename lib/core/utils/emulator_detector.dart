import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Lightweight helper that detects whether the app is running inside an
/// Android emulator (or the iOS Simulator on macOS).
///
/// Usage:
///   await EmulatorDetector.init();   // call once in main() or early widget
///   if (EmulatorDetector.isEmulator) { ... }
class EmulatorDetector {
  EmulatorDetector._();

  static bool _isEmulator = false;
  static bool _initialized = false;

  /// Whether the current device is an emulator / simulator.
  /// Always `false` until [init] has been awaited.
  static bool get isEmulator => _isEmulator;

  /// Async detection — call once (e.g. in main() before runApp).
  /// Safe to call multiple times; subsequent calls are no-ops.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      if (kIsWeb) {
        _isEmulator = false;
        return;
      }

      final info = DeviceInfoPlugin();

      if (Platform.isAndroid) {
        final android = await info.androidInfo;
        // isPhysicalDevice == false  →  emulator
        _isEmulator = !android.isPhysicalDevice;
      } else if (Platform.isIOS) {
        final ios = await info.iosInfo;
        _isEmulator = !ios.isPhysicalDevice;
      } else {
        // Desktop / web — never an emulator for our purposes
        _isEmulator = false;
      }
    } catch (_) {
      _isEmulator = false;
    }
  }
}
