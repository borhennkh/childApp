import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../constants/app_constants.dart';

/// Android MethodChannel → Kotlin monitoring / blocking stack.
class NativeMonitoringBridge {
  NativeMonitoringBridge._();

  static const MethodChannel _channel = MethodChannel('com.smartscreens/monitoring');

  static bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Starts foreground polling, usage upload, and accessibility-driven blocking.
  static Future<void> start({
    required String deviceId,
    String? djangoBaseUrl,
  }) async {
    if (!_supported) return;
    final base = djangoBaseUrl ?? AppConstants.djangoBaseUrl;
    try {
      await _channel.invokeMethod<void>('startMonitoring', <String, dynamic>{
        'apiBaseUrl': base,
        'deviceId': deviceId,
      });
    } catch (e, st) {
      debugPrint('NativeMonitoringBridge.start failed: $e\n$st');
    }
  }

  static Future<void> stop() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('stopMonitoring');
    } catch (e, st) {
      debugPrint('NativeMonitoringBridge.stop failed: $e\n$st');
    }
  }

  static Future<void> blockApp({
    required String packageName,
    String appName = '',
  }) async {
    if (!_supported) return;
    await _channel.invokeMethod<void>('blockApp', <String, dynamic>{
      'packageName': packageName,
      'appName': appName,
    });
  }

  static Future<void> unblockApp({required String packageName}) async {
    if (!_supported) return;
    await _channel.invokeMethod<void>('unblockApp', <String, dynamic>{
      'packageName': packageName,
    });
  }

  static Future<List<String>> getBlockedPackages() async {
    if (!_supported) return [];
    final raw = await _channel.invokeMethod<List<dynamic>>('getBlockedApps');
    if (raw == null) return [];
    return raw.map((e) => e.toString()).toList();
  }

  /// Returns true if the "Usage Access" (PACKAGE_USAGE_STATS) permission is granted.
  static Future<bool> checkUsageAccess() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('checkUsageAccess') ?? false;
    } catch (e) {
      debugPrint('NativeMonitoringBridge.checkUsageAccess failed: $e');
      return false;
    }
  }

  /// Opens the Android "Usage Access" system settings screen.
  static Future<void> openUsageAccessSettings() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('openUsageAccessSettings');
    } catch (e) {
      debugPrint('NativeMonitoringBridge.openUsageAccessSettings failed: $e');
    }
  }

  /// Returns true if the BlockingAccessibilityService is enabled in system settings.
  static Future<bool> checkAccessibilityEnabled() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('checkAccessibilityEnabled') ?? false;
    } catch (e) {
      debugPrint('NativeMonitoringBridge.checkAccessibilityEnabled failed: $e');
      return false;
    }
  }

  /// Opens the Android Accessibility settings screen.
  static Future<void> openAccessibilitySettings() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('openAccessibilitySettings');
    } catch (e) {
      debugPrint('NativeMonitoringBridge.openAccessibilitySettings failed: $e');
    }
  }

  /// Returns true if the app is whitelisted from Android battery optimization
  /// (Doze). When false, the OS can kill the foreground service after a few
  /// hours of inactivity — especially on Xiaomi/Huawei/Oppo/Vivo ROMs.
  static Future<bool> checkBatteryOptimizationIgnored() async {
    if (!_supported) return true;
    try {
      return await _channel
              .invokeMethod<bool>('checkBatteryOptimizationIgnored') ??
          false;
    } catch (e) {
      debugPrint(
          'NativeMonitoringBridge.checkBatteryOptimizationIgnored failed: $e');
      return false;
    }
  }

  /// Prompts the user to whitelist this app from battery optimization. Opens
  /// the per-app dialog when possible, falls back to the settings list.
  static Future<void> requestBatteryOptimizationExemption() async {
    if (!_supported) return;
    try {
      await _channel
          .invokeMethod<void>('requestBatteryOptimizationExemption');
    } catch (e) {
      debugPrint(
          'NativeMonitoringBridge.requestBatteryOptimizationExemption failed: $e');
    }
  }
}
